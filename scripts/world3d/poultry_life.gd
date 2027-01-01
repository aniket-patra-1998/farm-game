class_name PoultryLife
extends RefCounted
## The Poultry Farm's birds (claude/poultry-farm-merge-design-2027-01-01.md, "The farm in the world"): the player's
## own, the rarest first, each with a place of its own. Land birds keep to the terrace, its steps and the yard, water
## birds to the lake, the deck and the duck house's nets. One or two of them walk a round over the bridges. They are
## the yard's ordinary animals (BuildingFill.residents, Animal3D, AnimalBehaviour); this plans where they go, stop by
## stop, so none walks through a wall, off a step or into the water:
##   a round is a ring of stops; where a bird rests it may also sleep, or go in; between two rests it walks on;
##   only one land bird at a time is on the steps or the bridge, so none meets another there;
##   in hard rain the land birds go home by the steps and in at the coop's door, and the ducks stay out (owner, 1 Jan);
##   the lake's ducks sleep on its bank, and sit there while it is frozen.
## Every place here is on the six tiles the farm is drawn on (PoultryPlan); K brings it to the five it stands on.

enum Who { LAND, WATER }

const K := PoultryPlan.SHARE
const LIGHTER := 0.5        # a bird is small on the screen: it takes its lighter shapes this much nearer (lod_bias)
const PER_YARD := 1.5       # birds here for each one a yard may show (Quality `yard_most`): it is two homes in one
const LEAF_OVER := 0.0125   # a fallen leaf lies this far over the ground..
const LAKE_TOP := 0.0375     # ..and the lake's water stands this high (tiles)
const AT_START := 0.12       # a bird this near the first stop of its round is there (tiles)
const DOOR_CLEAR := 0.35     # ..and one this far from the coop's door is out of the next one's way
const LATER := 0.4          # seconds each bird sets off after the one before it, so they are not all in step
const LAPS := 12            # how finely a duck's swim to and fro is laid out
const SWAY := 0.07          # ..and how far it weaves about its way, of the lake's reach
const NET_TALL := 0.4       # a bird no taller than this (tiles) fits behind the duck house's nets
const HUB := Vector2(1.75, 4.35)         # the yard's crossing: from the steps to the bridge
const BY_DOOR := Vector2(1.28, 3.02)     # before the coop's door, on the terrace..
const IN_DOOR := Vector2(1.28, 2.72)     # ..and in it
const ON_ISLE := Vector2(3.7, 4.36)      # where the yard's bridge comes onto the island
const GIFT_AT := Vector3(4.72, 0.1, 4.5)     # where the golden egg of the day lies, at the statue's foot..
const GIFT_TALL := 0.3       # ..and how big it is
const COOP_Z := Vector3(1.28, 0.95, 3.0)    # where the coop's "z z z" floats at night..
const LODGE_Z := Vector3(4.55, 0.85, 2.6)   # ..and the duck house's

## Each bird's place, the first to be filled (and the last to go from view) first:
## `round`: its stops, [x, z, the seconds it rests there (0: it walks on), what it does], or a place walked through
## by
##     its name (`_named`);
##   `swims`: to and fro along the lake between two angles round it, so far out of its reach, coming ashore at `bank`;
##   `net`: it stands behind a net of the duck house: [where, the way it faces].
const PLACES: Array[Dictionary] = [
	{"who": Who.LAND, "leads": "chicken", "round": [[1.2, 3.2, 2.0, "graze"], "top", "foot",
		[1.75, 4.35, 1.0, "look"], "in", "in_isle", [3.7, 4.38, 2.0, "graze"], [4.12, 4.6, 2.5, "graze"],
		[3.7, 4.36, 0.0, ""], "in_isle", "in", [1.75, 4.35, 0.0, ""], "foot", "top"]},
	{"who": Who.WATER, "swims": [34.0, 66.0, 0.76], "bank": Vector2(4.55, 4.72)},
	{"who": Who.LAND, "round": [[0.5, 3.05, 4.0, "graze"], [0.9, 3.2, 3.0, "graze"], [0.7, 2.98, 1.5, "look"]]},
	{"who": Who.WATER, "net": [Vector3(5.26, 0.28, 1.9), 4.9]},
	{"who": Who.LAND, "crows": true, "round": [[1.2, 4.74, 5.0, "look"], [1.3, 4.95, 4.0, "look"]]},
	{"who": Who.WATER, "swims": [74.0, 108.0, 0.72], "bank": Vector2(3.82, 4.7)},
	{"who": Who.LAND, "round": [[0.6, 4.9, 2.0, "graze"], [0.95, 5.2, 2.5, "graze"], [0.7, 4.4, 2.0, "look"]]},
	{"who": Who.WATER, "net": [Vector3(5.0, 1.31, 1.8), 4.9]},
	{"who": Who.WATER, "leads": "duck", "round": [[4.6, 2.16, 2.0, "look"], "back", "back_isle", [4.72, 3.8, 0.0, ""],
		[4.8, 4.2, 0.8, "look"], [5.4, 4.45, 1.5, "graze"], [5.45, 4.1, 1.0, "graze"], [5.4, 4.45, 0.0, ""],
		[4.8, 4.2, 0.0, ""], [4.72, 3.8, 0.6, "look"], "back_isle", "back"]},
	{"who": Who.LAND, "round": [[2.0, 3.02, 3.0, "graze"], [1.78, 3.1, 2.0, "graze"], [1.9, 2.98, 1.5, "look"]]},
	{"who": Who.WATER, "swims": [126.0, 164.0, 0.78], "bank": Vector2(2.6, 5.02)},
	{"who": Who.WATER, "net": [Vector3(5.52, 0.28, 1.9), 4.5]},
	{"who": Who.LAND, "round": [[1.9, 5.2, 3.0, "graze"], [2.15, 5.45, 2.5, "graze"], [1.75, 4.95, 2.0, "look"]]},
	{"who": Who.WATER, "swims": [-148.0, -112.0, 0.72], "bank": Vector2(3.46, 3.6)},
	{"who": Who.WATER, "net": [Vector3(5.28, 1.31, 1.8), 4.6]},
]

var _yard: BuildingFill
var _gift: Node3D                    # the golden egg of the day (lay_gift)
var _walks: Array[Dictionary] = []   # one for each bird on a round (_plan)
var _crossing: Animal3D              # the land bird on the steps or the bridge now


## The life of `yard`, or null where it is not a Poultry Farm.
static func in_yard(yard: BuildingFill) -> PoultryLife:
	if yard.feature("poultry_manor").is_empty():
		return null
	var life := PoultryLife.new()
	life._yard = yard
	return life


## Who of those living `inside` has each of the first `most` places: [[a bird's id, its place]], never more of a kind
## than live there. Young ones are not among them: they come out behind a grown one (PoultryMoments).
static func who_shows(inside: Dictionary, most: int) -> Array:
	var order := {Who.LAND: _one_of_each(inside, false), Who.WATER: _one_of_each(inside, true)}
	var out: Array = []
	for place in PLACES:
		if out.size() >= most:
			break
		var left: Array[String] = order[place["who"]]
		var who := ""
		for id in left:
			if place.has("net") and BuildingFill.height_of(id) > NET_TALL:
				continue
			if _crows(id) and not place.has("crows") and left.size() > 1:
				continue   # (he has a place of his own)
			if who == "" or (_crows(id) and place.has("crows")):
				who = id
			elif place.has("leads") and not _kin(who, place["leads"]) and _kin(id, place["leads"]):
				who = id   # (young ones come out behind it: their own kind's mother)
		if who == "":
			continue
		left.erase(who)
		out.append([who, place])
	return out


static func _kin(id: String, family: String) -> bool:
	return str(Game.item_data(id).get("family", "")) == family


## The grown birds living `inside`, of the land or the water, as they are shown: one of each kind, the rarest first
## (a limited one before any other), then a second of each..., so the farm shows all there is before any twice.
static func _one_of_each(inside: Dictionary, water: bool) -> Array[String]:
	var left := {}
	for id: String in inside:
		if int(inside[id]) > 0 and is_water_bird(id) == water and not AnimalRig.of(BuildingFill.item_of(id)).young:
			left[id] = int(inside[id])
	var kinds: Array[String] = []
	for id in BuildingFill.rarest(left, 1 << 20):
		if not kinds.has(id):
			kinds.append(id)
	var limited := kinds.filter(func(id: String) -> bool: return Game.item_data(id).get("limited", false))
	kinds = (limited + kinds.filter(func(id: String) -> bool: return not id in limited)) as Array[String]
	var out: Array[String] = []
	while out.size() < PLACES.size() and not left.is_empty():
		for id in kinds:
			if left.has(id):
				out.append(id)
				left[id] -= 1
				if left[id] <= 0:
					left.erase(id)
	return out


## Whether `id` lives on the water: what the farm's pond held, not its coop.
static func is_water_bird(id: String) -> bool:
	return (Game.catalog.get_def(str(_who()["water_from"])) as BuildingDef).holds().has(id)


## Whether `id` crows (in any coat): its place is the one a crow carries from.
static func _crows(id: String) -> bool:
	var crows: Array = _who()["crows"]
	return crows.has(str(Game.item_data(id).get("family", ""))) or crows.has(id)


## The farm's row of data/home_events.json: which birds are its water's, and which crow.
static func _who() -> Dictionary:
	return HomeEvents.rows()["poultry_farm"]


## The golden egg of the day at the statue's foot, while it is there to take.
func lay_gift(there: bool) -> void:
	if there and _gift == null:
		_gift = MergeEgg.laid(GIFT_TALL)
		_gift.position = GIFT_AT * K
		_yard.add_child(_gift)
	elif _gift != null:
		_gift.visible = there


## Stands the birds living `inside` in their places.
func stand(inside: Dictionary) -> void:
	_yard.clear_residents()
	_walks.clear()
	_crossing = null
	for one: Array in who_shows(inside, roundi(float(Quality.value("yard_most")) * PER_YARD)):
		var place: Dictionary = one[1]
		if place.has("net"):
			var at: Vector3 = place["net"][0]
			var a := _bird(one[0], at * K)
			a.behaviour.posted = true
			a.behaviour.face = float(place["net"][1])
			a.heading = a.behaviour.face
			continue
		_plan(one[0], place)


func _bird(id: String, at: Vector3) -> Animal3D:
	var mind := AnimalBehaviour.new(AnimalRig.of(BuildingFill.item_of(id)), _yard.uid * 131
		+ _yard.residents.size() * 17, Vector2.ONE)
	mind.planned = true
	mind.walk_ok = func(_from: Vector2, _to: Vector2) -> bool: return false   # (only where it is told)
	var a := Animal3D.create(BuildingFill.item_of(id), mind, at, 1.0)
	for part: GeometryInstance3D in a.find_children("*", "GeometryInstance3D", true, false):   # not-ui
		part.lod_bias = LIGHTER
	_yard.add_child(a)
	a.set_meta(BuildingFill.SPOT, Vector2(at.x, at.z))
	a.housed = true
	a.calm = not _yard.near
	_yard.residents.append(a)
	return a


## A bird on its round: {"a": it, "ring": its own stops, "plan": those it follows now, "at": which of them it is
## going to or at, "land": it is a land bird, "lake": it keeps to the lake, "home": it is on its way in, or in}.
func _plan(id: String, place: Dictionary) -> void:
	var ring: Array[Dictionary] = _ring_of(place)
	var from: Vector2 = ring[0]["at"]
	var a := _bird(id, Vector3(from.x, 0.0, from.y) * K)
	var way: Vector2 = (ring[1]["at"] as Vector2) - from
	a.heading = atan2(-way.y, way.x)
	a.perch = PoultryPlan.stands(from) * K
	a.afloat = place.has("swims") and not PondLife.frozen()
	if place.has("swims"):
		a.behaviour.roost_at = _px(place["bank"], from)
	var one := {"a": a, "ring": ring, "plan": ring, "at": 0, "land": place["who"] == Who.LAND, "home": false,
		"lake": place.has("swims"),
		"from": from, "leads": place.get("leads", "") if _kin(id, place.get("leads", "")) else "", "laps": 0}
	a.behaviour.rest_here(str(ring[0]["does"]), float(ring[0]["rest"]) + _yard.residents.size() * LATER)
	a.update(0.0)
	_walks.append(one)


static func _ring_of(place: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if place.has("swims"):
		var row: Array = place["swims"]
		for i in LAPS:
			var t := 2.0 * i / LAPS
			var p := PoultryPlan.on_shore(lerpf(row[0], row[1], t if t <= 1.0 else 2.0 - t), float(row[2])
				+ SWAY * sin(i * 1.7))
			out.append({"at": Vector2(p.x, p.z), "rest": 1.6 if i % 4 == 2 else 0.0, "does": "graze" if i % 8 == 2 else ""})
		return out
	for stop: Variant in place["round"]:
		out.append(_named(stop) if stop is String else {"at": Vector2(stop[0], stop[1]), "rest": float(stop[2]),
			"does": stop[3]})
	return out


## A place by its name: either end of the steps, or of a bridge. Nobody stops there.
static func _named(what: String) -> Dictionary:
	var at := Vector3.ZERO
	match what:
		"top": at = Vector3(PoultryPlan.STAIR.x, 0, PoultryPlan.YARD.end.y - 0.05)
		"foot": at = Vector3(PoultryPlan.STAIR.x, 0, PoultryPlan.YARD.end.y + PoultryPlan.STAIR_OUT + 0.1)
		"in": at = PoultryPlan.ways()[0][0]
		"in_isle": at = PoultryPlan.ways()[0][1]
		"back": at = PoultryPlan.ways()[1][0]
		"back_isle": at = PoultryPlan.ways()[1][1]
	return {"at": Vector2(at.x, at.z), "rest": 0.0, "does": ""}


static func _stop(at: Vector2, rest := 0.0, does := "") -> Dictionary:
	return {"at": at, "rest": rest, "does": does}


## The way from `p` in to before the coop's door: over the bridge from the island, up the steps from the yard.
static func way_home(p: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if PoultryPlan.YARD.has_point(p):
		return out
	if p.distance_to(Vector2(PoultryPlan.ISLE_AT.x, PoultryPlan.ISLE_AT.z)) < PoultryPlan.ISLE:
		out.append_array([_stop(ON_ISLE), _named("in_isle"), _named("in"), _stop(HUB)])
	out.append_array([_named("foot"), _named("top"), _stop(BY_DOOR, 0.2, "look")])
	return out


## Each frame: who has reached a stop goes on to the next, or home.
func step() -> void:
	var wet := AnimalBehaviour.rain >= AnimalRig.weather("shelter_from", 0.5)
	for one in _walks:
		if is_instance_valid(one["a"]):
			_lead(one, wet)


func _lead(one: Dictionary, wet: bool) -> void:
	var a: Animal3D = one["a"]
	var mind := a.behaviour
	var plan: Array[Dictionary] = one["plan"]
	if mind.indoors:
		one["home"] = true
		if _crossing == a and (wet or AnimalBehaviour.night):
			_crossing = null
		elif not is_instance_valid(_crossing) and not wet and not AnimalBehaviour.night:
			_crossing = a
		mind.called_in = _crossing != a   # (out by the door one after another)
		return
	if one["home"] and not wet and mind.shelter_at.is_finite():   # (the rain is over and it has come out at the door)
		mind.shelter_at = Vector2.INF
		_send_back(one)
		return
	if one["home"]:   # (at the door, going in)
		mind.between = false
		return
	var here: Dictionary = plan[one["at"]]
	var there := mind.tour.is_empty() and mind.state != AnimalBehaviour.State.WALK and mind.tour_rests.is_empty()
	var rests := there and float(here["rest"]) > 0.0
	mind.between = not one["lake"] and (not rests or PoultryPlan.swims(here["at"]))
	if not rests:
		if mind.tour.is_empty() and float(here["rest"]) <= 0.0:   # (walked through: what comes next is known already)
			_next(one)
		elif _crossing == a and mind.tour.is_empty() and not wet and _clear_of_door(a):
			_crossing = null   # (off the steps or the bridge, on its way to where it rests: the next may come)
		return
	if _crossing == a:
		_crossing = null
	if AnimalBehaviour.night and not mind.between and not (one["land"] and wet):
		return   # (it sleeps where it rests)
	if one["land"] and wet:
		_send_home(one)
		return
	_next(one)


## The stop after the one `one` is at is put before it; one that is walked through only leads onto the steps or a
## bridge, which a land bird takes when no other is on them.
func _next(one: Dictionary) -> void:
	var a: Animal3D = one["a"]
	var plan: Array[Dictionary] = one["plan"]
	var k: int = one["at"] + 1
	if k >= plan.size():
		if not is_same(one["plan"], one["ring"]):   # (back at its own round)
			one["plan"] = one["ring"]
			plan = one["ring"]
		else:
			one["laps"] += 1
		k = 0
	var to := plan[k]
	if one["land"] and float(to["rest"]) <= 0.0 and _crossing != a:
		if is_instance_valid(_crossing):
			return
		_crossing = a
	one["at"] = k
	a.behaviour.tour.append(_px(to["at"], one["from"]))
	a.behaviour.tour_rests.append(float(to["rest"]))
	a.behaviour.tour_acts.append(str(to["does"]))


static func _clear_of_door(a: Animal3D) -> bool:
	return Vector2(a.position.x, a.position.z).distance_to(IN_DOOR * K) > DOOR_CLEAR


func _send_home(one: Dictionary) -> void:
	var a: Animal3D = one["a"]
	var here := Vector2(a.position.x, a.position.z) / K
	if is_instance_valid(_crossing) and _crossing != a:
		return   # (its turn on the steps, or at the door, comes)
	_crossing = a
	var way := way_home(here)
	if way.is_empty():   # (on the terrace already: in)
		one["home"] = true
		a.behaviour.shelter_at = _px(IN_DOOR, one["from"])
		a.behaviour.between = false
		return
	var plan: Array[Dictionary] = [_stop(here)]
	plan.append_array(way)
	one["plan"] = plan
	one["at"] = 0
	_next(one)


## Out at the coop's door after the rain: back to the start of its round, the way it came in.
func _send_back(one: Dictionary) -> void:
	one["home"] = false
	var back := way_home(one["ring"][0]["at"])
	back.reverse()
	var plan: Array[Dictionary] = [_stop(IN_DOOR)]
	plan.append_array(back)
	if not back.is_empty():
		plan[1] = _stop(BY_DOOR)
	one["plan"] = plan
	one["at"] = 0


static func _px(p: Vector2, from: Vector2) -> Vector2:
	var off := (p - from) * K
	return IsoProjection.grid_of(Vector3(off.x, 0.0, off.y))


## Whether the yard's place `p` is open water to a bird, and how high the ground is there.
static func swims(p: Vector2) -> bool:
	return PoultryPlan.swims(p / K)


static func ground(p: Vector2) -> float:
	return PoultryPlan.stands(p / K) * K


## How high a leaf comes to lie at `p` of the yard: on the grass, the terrace or the lake.
static func leaf_lands(p: Vector2) -> float:
	return maxf(ground(p) + LEAF_OVER, LAKE_TOP)


## The bird of `family` that leads a line of young on its round (PoultryMoments): a hen over the yard's bridge, a
## duck over the other. {} when none does, or it is not at the start of its round.
func leader(family: String) -> Dictionary:
	for one in _walks:
		if one["leads"] == family and is_same(one["plan"], one["ring"]) and one["at"] <= 1 and is_at_start(one):
			return one
	return {}


## Whether the bird of `one` is where its round begins.
static func is_at_start(one: Dictionary) -> bool:
	var a: Animal3D = one["a"]
	return Vector2(a.position.x, a.position.z).distance_to((one["ring"][0]["at"] as Vector2) * K) < AT_START


## Its doors' places for the "z z z" of a night: the coop's while a land bird lives here, the duck house's while a
## duck does.
func beds() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for land: bool in [true, false]:
		var any := false
		for one in _walks:
			if one["land"] == land and is_instance_valid(one["a"]):
				any = any or AnimalBehaviour.night or (one["a"] as Animal3D).behaviour.indoors
		out.append(_yard.to_global((COOP_Z if land else LODGE_Z) * K) if any else Vector3.INF)
	return out
