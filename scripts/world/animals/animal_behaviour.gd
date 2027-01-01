class_name AnimalBehaviour
extends RefCounted
## What one animal is doing. FarmVille's animals stood, wandered a little near their spot and ate; this
## keeps that rhythm and adds our own touch: real walk cycles, grazing and chewing, looking around, the
## odd flap or tail fan, and babies of every species sharing one temperament (their rig's young
## behaviour): restless, with bursts of bouncing play. Runs a small state machine and writes an
## AnimalPose every frame; the animal's piece reads `offset` and `facing`.
##
## Every value eases toward its target (no snapping), the walk cycle advances with the ground actually
## walked (so feet stay planted), and each animal has its own random stream, seeded by its uid, so a farm
## looks the same every time it loads but no two animals move in step.

enum State { IDLE, WALK, GRAZE, LOOK, FLAP, DISPLAY, FROLIC, SLEEP, REST }

const HOLD_MOST := 2.4          # seconds it looks round or flaps on end while it is held (hold)
const FRAME_MOST := 0.1          # seconds one frame of its life is at most
const TURN_SPEED := 7.0          # facing changes through 0: the body narrows, then widens the other way
const STRIDE_EASE := 7.0         # how fast the legs blend between standing and walking
const HEAD_DOWN_EASE := 3.2      # lowering the head to graze
const HEAD_UP_EASE := 5.0
const PECK_RATE := 1.1           # pecks a second while pecking (a hen's unhurried dips, not a woodpecker)
const BIRD_HEAD := 2.0           # a bird lowers and lifts its head this many times as fast as a grazer
const BLINK_EVERY := Vector2(2.0, 6.0)
const BLINK_TIME := 0.13
const EAR_EVERY := Vector2(2.5, 8.0)
const EAR_TIME := 0.35
const SWISH_EVERY := Vector2(3.0, 9.0)
const SWISH_TIME := 1.2
const START_SPREAD := 0.85      # how far into its wander range an animal starts (of the range)
const MIN_WALK := 0.35           # a walk covers at least this share of the wander range
const ARRIVED := 0.6             # px
const FROLIC_SPEED := 2.4        # a frolic is a dash: this many times walking speed
const AIR := 0.8                 # of a bounding stride it is off the ground; the rest it lands and gathers
const AIR_PACE := 1.2            # it covers ground faster in the air than its even pace..
const HOP_AIR := 0.62            # a hopper's own (tools/animal_art motion.py HOP_AIR: its file's hop is made to it)..
const HOP_AIR_PACE := 1.8        # ..quick through the air, and a breath on the ground before the next (owner, 26 Dec)
const HOP_LAND_PACE := 0.58
const LAND_PACE := 0.4           # ..and checks as it lands (its weight comes down before it springs again)
const TOUR_PECK := 0.6           # a bird leading its young pecks at a stop of its round this share of the time
const TOUR_WALK_ON := 1.0         # seconds more a walk of its round goes on when its time is up short of the spot
const TRICK_REST := 0.8           # seconds it stands after its trick
const SIT_DOWN := 0.4             # seconds it takes to sit down..
const SIT_UP := 0.3               # ..and to get up
const BEHIND_SLACK := 0.6         # one in a line sets off again once it is this much of its gap out of place..
const LINE_WALK := 0.6            # ..walking at least this long (seconds) before it looks again
const CUD := Vector3(6.5, 0.35, 0.55)   # one lying down chews its cud: how fast, in spells how often, how far
const CATCH_UP := 1.8             # how much faster than its pace one in a line goes when it has fallen behind
const TURN_FREE := 0.7           # radians off its way it may be and still walk on (it curves round)
const TURN_HOLD := 2.0           # this far off it stands and comes round first (owner, 17 Dec: fewer stops to turn)
const SHUFFLE := 0.45            # how much of a stride its legs take stepping round on the spot
const SHUFFLE_FOR := 0.2         # seconds its legs stay ready after the last step of a turn
const JUMP_TIME := 0.32          # seconds a tapped animal's start takes, up and down
const STILL_FOR := 9.0           # seconds one that stands still will go on doing so (asked again each frame)
const SHOW_TIME := 0.9           # seconds a limited animal shows off for when tapped: its head tosses, its tail goes
const TOSS := 0.9                # how far its head swings in that, each way (of a full look)
const TOSS_EASE := 12.0          # and how quickly the head follows the toss (a look eases at 4)
const SHAKE_TIME := 1.1          # seconds a long coat's shake takes
const FROLIC_AGAIN := 0.45       # chance a frolic runs straight into another
const POKE_LOOK := 1.6           # seconds a tapped animal looks round at you
const HUNGRY_SHARE := 0.7        # of a hungry animal's choices that are to look up and about for feed
const SLEEP_SHARE := 0.85        # of an animal's choices at night that are to sleep
const FROZEN_SIT_SHARE := 0.7   # of a pond bird's choices on a frozen day that are to sit down on the bank
const SLEEP_HEAD := 0.75         # how low a sleeping animal's head hangs (1: grazing)
const SLEEP_BREATH := 1.1        # a sleeper's breathing, slower than awake (2.1)
const SLEEP_DOWN := 2.4          # how fast it settles into its sleeping pose (a second: 1 / this)..
const SLEEP_UP := 3.2            # ..and is up again when it wakes
const POKE_HOP := 0.45           # how high it starts when tapped (of a frolic's bounce)
const LIE_DOWN := 0.9            # how fast it lies down to rest (a second: 1 / this)..
const LIE_UP := 1.8              # ..and is on its feet again
const LYING := 0.25              # this far down it is not on its feet yet: it does not walk
const BEAT_LIFTS := 0.12         # how far a stroke of its wings lifts it off its feet (of a hop)
const FLAP_LOOK := 0.55          # how far it lifts its head as it beats them (of a full look)
const STARTLED := 0.7            # how far a bird throws its wings open as it starts or hops
const WING_STARTS := 0.72        # where in a beat they are as they open: on the way up
const RUNS_BEATING := 0.6        # how wide a bird beats them as it dashes about
const REST_LOOKS := 0.3          # how fast one lying down turns its look about (radians a second)..
const REST_LOOK := 0.7           # ..and how far (of a full look)
const WATER_FLAPS := 0.06        # how often what a bird on the water does next is to rise in it and beat its wings
const TRICK_SHARE := 0.02        # how often what one does next is its trick
const LOUNGE_SHARE := 0.6        # how often what a goat up on its table does next is to lie down there
const POSTED_LOOKS := 0.6        # how much of its time one in a doorway looks about

const DURATIONS := {
	State.IDLE: Vector2(2.5, 6.0),     # (fewer, longer, calmer doings: owner, 17 Dec, "more natural")
	State.WALK: Vector2(3.0, 7.0),     # the most a walk may take
	State.GRAZE: Vector2(5.0, 11.0),
	State.LOOK: Vector2(1.8, 3.5),
	State.FLAP: Vector2(2.2, 3.1),     # (three or four beats, unfolding and folding away: WingBeat)
	State.DISPLAY: Vector2(2.5, 4.0),
	State.FROLIC: Vector2(1.0, 2.2),
	State.SLEEP: Vector2(9.0, 20.0),   # a doze: then it may stir, look about, and doze again
	State.REST: Vector2(16.0, 40.0),   # lying down awake
}

## What a young one is less patient at (`_waits`, the rigs' `waits`: a share of a grown one's time).
const WAITS: Array[State] = [State.IDLE, State.GRAZE, State.LOOK, State.REST]

## Night on the farm (Main sets it from the day's light; never with "always daytime"): the animals sleep.
static var night := false
static var rain := 0.0             ## how hard it rains, 0..1 (main.gd, the weather): see AnimalRig.weather
static var hour := 12.0           ## the farm's hour of the day (main.gd): its rhythm, AnimalRig.busy_at
static var frozen := false        ## the ponds are frozen over (main.gd, PondLife.frozen): their birds sit on the bank


var rig: AnimalRig
var pose := AnimalPose.new()
var state: State = State.IDLE
var offset := Vector2.ZERO       ## from the animal's home spot (its tile centre), in px
## How quick it is on its feet beside a cow (the rigs' `nimble`: small animals more, the young most of all): how fast
## it turns, gets into its stride, lies down and gets up.
var nimble := 1.0
var facing := 1.0                ## the way it's heading: 1 right, -1 left
var shown_facing := 1.0          ## eases toward facing (the turn)
var range_px := Vector2(14, 7)   ## how far it may wander: an ellipse, flattened like the ground
var hungry := false              ## its home is waiting to be fed (BuildingFill): it looks about instead of grazing
var noticed := 0.0               ## seconds left looking at whoever tapped it
## Whether its model has a sleeping pose of its own (Animal3D says: a file with the `sleep` move): then it sleeps
## as its family does (docs/ANIMAL_SLEEP.md), not with its head hung low.
var lies := false
var wing_rate := WingBeat.RATE   ## its wing beats a second (its body says, by its size: Animal3D)
var on_water := false             ## it is swimming (Animal3D)
var struck := false               ## its wings came down, not yet told of (Animal3D.take_stroke: a splash)
var flying := false               ## it is in the air (RoofPerch): its wings beat till it is down
var can_rest := false            ## its model can lie down awake, and it is on dry ground (its body says: Animal3D)
## What its place in its home's yard is for (YardLife: a fixed place each): "rest" (it lies down there), "drink" (it
## stands at the water trough), "eat" (at the food trough), or "" (as it likes). It keeps to it till it is moved.
var habit := ""
var face := INF                  ## the heading it stands with there, radians (INF: either way side-on to the view)
var sip := 1.0                   ## how low its head goes to what it drinks or eats there (1: the ground)
var shelter_at := Vector2.INF    ## its home's door, from its home spot, in px (BuildingFill): its way in from rain
## Where it sleeps at night, from its home spot, in px (BuildingFill: a pond's birds on its bank by their house,
## not asleep on the water; owner, 3 Dec).
var roost_at := Vector2.INF
var roost_via := Vector2.INF     ## a point it goes by into its roost and out again (a duck lodge's ramp foot)
var roost_in_rain := false        ## its roost is under a roof (a duck lodge): it goes there in the rain too
var called_in := false            ## its home has it in for now (YardLife: the time of day)
var indoors := false             ## it has gone in out of the rain: its body is not shown until it comes out
var stride_tiles := 0.0          ## the ground one cycle of its legs covers, in tiles (its body says: Animal3D)
var thought_at := 0.0            ## when it last thought, on the farm's clock (catch_up)
var going := Vector2.ZERO        ## the way it is walking, in px (a direction; zero while it stays where it is)
var showy := false               ## it shows off when tapped (a limited animal: its body says, Animal3D)
var shakes := false              ## its coat has a shake of its own (a long coat: its body says), shown if one starts
## Ready to be collected (FarmLife, BuildingFill; our own touch, owner 5 Dec): now and then it turns to you and
## calls, so a ready animal is seen and heard on the farm, not only in its bubble.
var ready := false
var calling := false             ## it calls now: its body voices it once (Animal3D), if it is on screen
## A young one's mother close by (FarmLife, BuildingFill; owner 5 Dec): it keeps to her side and, when she sets
## off, goes after her.
var mother: AnimalBehaviour
var leader: AnimalBehaviour      ## one it walks or swims close behind, in a line (HomeEvents: ducklings, chicks)
var leader_from := Vector2.ZERO  ## the leader's home spot from this one's, in px
var gap := 0.0                   ## how far behind its leader it keeps, in px
var tour: Array[Vector2] = []    ## spots it goes to in turn, from its home spot, in px, pausing at each (HomeEvents)
var tour_rests: Array[float] = []  ## seconds it stands at each spot of its round (none: a short pause; 0: on at once)
var tour_acts: Array[String] = []  ## what it does at each rest of its tour: "graze", "look", "sit" (HomeEvents)
var keep_facing := false         ## standing, it keeps the way it faces (a staged animal never turns: HomeEvents)
var pace := 1.0                  ## its walks this many times its usual pace (a staged family, brisk: HomeEvents)
var lounges := false              ## ..but it may lie down there (a goat up on its climbing table)
var posted := false               ## it keeps to a doorway or a stall: it looks about there, no walks or tricks
var walk_ok: Callable            ## (from, to) in px -> whether a walk of its own may go there (PondPaths)
var mother_from := Vector2.ZERO  ## her home spot from this one's, in px

var planned := false             ## another plans where it goes, stop by stop (PoultryLife): it never turns back alone
var between := false             ## ..and it is between two places it may stay: it walks on before it sleeps or goes in

var _rng := RandomNumberGenerator.new()
var _via_passed := false          # it has come by roost_via on its way in
var _roosted := false             # it has been at a roost it leaves by roost_via
var _left := 0.0                 # seconds left in this state
var _target := Vector2.ZERO
var _to_shelter := false         # the walk it is on ends at its home's door
var _to_roost := false           # the walk it is on ends where it sleeps the night
var _look_to := 0.0
var _blink_in := 0.0
var _blink_left := 0.0
var _ear_in := 0.0
var _ear_left := 0.0
var _swish_in := 0.0
var _swish_left := 0.0
var _phase := 0.0                # a per-animal offset for the slow idle motions
var _waits := 1.0                # how long it stays at one thing, of its kind's time (a young one soon tires of it)
var _off_course := 0.0           # radians its body still has to come round to face its way (turned)
var _shuffle := 0.0              # seconds its legs stay stepping after a turn on the spot
var _farmer_again := 0.0        # seconds before it may turn to watch the farmer again
var _jump := 0.0                 # seconds left of the start it gives when tapped
var _show := 0.0                 # seconds left of its showing off
var _shake := 0.0                # seconds left of its coat's shake
var _eat_hop := false            # its eating (eat) ends in a little hop
var _touring := false             # it is walking to a spot of its tour
var _trick := {}                 # the trick it is doing (AnimalTrick; {}: none)
var _trick_at := 0.0             # ..and how far through it, 0..1
var _sitting := false             # sat down at a rest of its tour (tour_acts "sit")
var _follow_soon := false        # its mother has set off: its next choice is to go after her


func _init(animal_rig: AnimalRig, seed_value: int, wander: Vector2) -> void:
	rig = animal_rig
	nimble = rig.num("nimble", 1.0)
	_waits = rig.num("waits", 1.0)
	range_px = wander
	_rng.seed = seed_value
	_phase = _rng.randf() * TAU
	facing = 1.0 if _rng.randf() < 0.5 else -1.0
	shown_facing = facing
	# Each starts somewhere of its own inside its range, so a row of animals never stands in a straight line.
	var a := _rng.randf() * TAU
	offset = Vector2(cos(a) * range_px.x, sin(a) * range_px.y) * sqrt(_rng.randf()) * START_SPREAD
	_blink_in = _rng.randf_range(BLINK_EVERY.x, BLINK_EVERY.y)
	_ear_in = _rng.randf_range(EAR_EVERY.x, EAR_EVERY.y)
	_swish_in = _rng.randf_range(SWISH_EVERY.x, SWISH_EVERY.y)
	_enter(State.IDLE, _rng.randf_range(0.2, 3.0))  # start out of step with the others


func is_bird() -> bool:
	return rig.type == "bird"


## It thinks up to `now` (seconds on the farm's own clock, FarmLife.now), all the time since it last did in one step:
## called just before it is drawn, and every now and then while nobody sees it. A step of a second is safe: a walk
## never passes its goal, and everything eased stops at where it was going.
func catch_up(now: float) -> void:
	var since := now - thought_at
	if since > 0.0:
		thought_at = now
		update(since, since)


## A frame of its life. A long one (a hitch, the app resuming) is cut to `most`, so it isn't flung across the farm.
func update(delta: float, most := FRAME_MOST) -> void:
	delta = minf(delta, most)
	pose.time += delta
	_left -= delta
	if flying:
		state = State.FLAP
		_left = 1.0
	noticed = maxf(noticed - delta, 0.0)
	_farmer_again = maxf(_farmer_again - delta, 0.0)
	_shuffle = maxf(_shuffle - delta, 0.0)
	if state == State.WALK or state == State.FROLIC:
		_walk(delta)
	else:
		going = Vector2.ZERO
	if leader != null:
		_keep_behind()
	_watch_mother()
	if _left <= 0.0:
		if _eat_hop:
			_eat_hop = false
			_jump = JUMP_TIME   # (fed: it lifts its head and gives a little happy hop)
		_choose_next()
	_ease_body(delta)
	_idle_motions(delta)
	_play_trick(delta)
	shown_facing = move_toward(shown_facing, facing, delta * TURN_SPEED)


## The farmer walks by on its `side` (1 screen right, -1 left): one standing about, awake and not already
## looking turns to watch them a moment (AnimalRig.farmer), then carries on. Returns whether it did.
func see_farmer(side: float) -> bool:
	return notice(side, AnimalRig.farmer("look", 1.4))


## Something near catches its eye (the farmer walking by, a neighbour tapped): one standing about, awake and not
## already looking turns to it (`side`: 1 screen right, -1 left) for `seconds`, then carries on; not again for
## AnimalRig.farmer `again`. Returns whether it did.
func notice(side: float, seconds: float) -> bool:
	if _farmer_again > 0.0 or noticed > 0.0 or state in [State.SLEEP, State.WALK, State.FROLIC, State.LOOK, State.REST]:
		return false
	_farmer_again = AnimalRig.farmer("again", 9.0)
	_enter(State.LOOK, seconds)
	if side != 0.0:
		facing = signf(side)   # (after: it turns to them even in the rain)
	_look_to = 1.0
	return true


## Tapped: it stops what it's doing, gives a little start (a hop, or a flap for a bird) and looks round at
## you for a moment before carrying on.
func poke() -> void:
	noticed = POKE_LOOK
	_enter(State.LOOK, POKE_LOOK)
	_look_to = 1.0
	_target = offset
	_jump = JUMP_TIME
	if is_bird():
		pose.wing = maxf(pose.wing, STARTLED)
	if showy:
		_show = SHOW_TIME
		_swish_left = SWISH_TIME


## Fed (our own touch): it puts its head down to the feed and eats a moment, then gives a little happy hop.
func eat() -> void:
	noticed = 0.0
	_enter(State.GRAZE, AnimalRig.life("eat_time", 2.5))
	_eat_hop = true


## Its coat's shake starts now (it has one now and then on its own: `shakes`).
func shake() -> void:
	_shake = SHAKE_TIME


## Seconds left in what it's doing (tests).
func time_left() -> float:
	return _left


func _choose_next() -> void:
	calling = false
	_to_shelter = false
	_to_roost = false
	# Rain hard enough to go in from, and a home with a door: it walks to the door and goes in, and waits the rain
	# out indoors (BuildingFill does not draw it); the rain over, it is at the door again and carries on.
	if _wants_in() and not between:
		if not indoors:
			_target = shelter_at
			if absf(_target.x - offset.x) > 1.0:
				facing = signf(_target.x - offset.x)
			_to_shelter = true
			_enter(State.WALK)
		else:
			_enter(State.IDLE)
		return
	if indoors:   # (out again: from the door to its place)
		indoors = false
		if not planned:
			tour = [Vector2.ZERO] as Array[Vector2]
	# At night one with a roost goes there first, and sleeps the night through there (it does not wander back
	# onto the water to stir). One whose roost is under a roof (a duck lodge) goes there out of the rain too, and
	# in and out by its way in (the lodge's ramp: owner, 16 Dec).
	var wet := roost_in_rain and (called_in or rain >= AnimalRig.weather("shelter_from", 0.5))
	if (night or wet) and roost_at.is_finite():
		_via_passed = _via_passed or not roost_via.is_finite() or (roost_via - offset).length() <= ARRIVED
		if (roost_at - offset).length() > ARRIVED:
			_target = roost_at if _via_passed else roost_via
			if absf(_target.x - offset.x) > 1.0:
				facing = signf(_target.x - offset.x)
			_to_roost = true
			_enter(State.WALK)
		else:
			_roosted = roost_via.is_finite()
			_enter(State.SLEEP if night else State.IDLE)
		return
	if _roosted:   # (out of its roost the way it went in)
		if (roost_via - offset).length() > ARRIVED:
			_target = roost_via
			if absf(_target.x - offset.x) > 1.0:
				facing = signf(_target.x - offset.x)
			_enter(State.WALK)
			return
		_roosted = false
		_via_passed = false
	# A frozen pond (owner, 5 Dec): its birds keep to the bank by day too, sitting the cold out where they roost,
	# now and then standing to look about.
	if frozen and roost_at.is_finite():
		if (roost_at - offset).length() > ARRIVED:
			_target = roost_at
			if absf(_target.x - offset.x) > 1.0:
				facing = signf(_target.x - offset.x)
			_to_roost = true
			_enter(State.WALK)
		else:
			_enter(State.REST if _rng.randf() < FROZEN_SIT_SHARE else State.IDLE)
		return
	# At night most of what an animal does is sleep where it stands: head low, eyes shut, breathing slow. Now and
	# then one stirs (the rest of the time's choices), so a sleeping farm is still alive.
	if night and not between and _rng.randf() < SLEEP_SHARE:
		_enter(State.SLEEP)
		return
	# Leading a line of young (HomeEvents): to the next spot of its round, with a pause at each to peck or look.
	if _touring and state == State.WALK and (_target - offset).length() > ARRIVED:
		_left = TOUR_WALK_ON   # (still on its way to a spot of its tour, the last too: it walks on, not cut short)
		return
	if _touring and state == State.WALK and not tour_rests.is_empty():   # (its time ran out just as it came there)
		_rest_on_round()
		if _left > 0.0:
			_touring = false
			return
	_touring = false
	if not tour.is_empty():
		_touring = true
		_target = tour.pop_front()
		if absf(_target.x - offset.x) > 1.0:
			facing = signf(_target.x - offset.x)
		_enter(State.WALK)
		return
	# On the water it rises up now and then and beats its wings (owner, 23 Dec), in the rain too.
	if on_water and is_bird() and not rig.young and _rng.randf() < WATER_FLAPS:
		_enter(State.FLAP)
		return
	if habit != "":
		_keep_habit()
		return
	# Hungry (its home's trough is empty): it leaves off grazing and playing and looks up and about for its feed.
	if hungry and _rng.randf() < HUNGRY_SHARE:
		_look_to = _rng.randf_range(0.2, 1.0)
		_enter(State.LOOK)
		return
	# Ready to be collected: now and then it turns round to you and calls.
	if ready and _rng.randf() < AnimalRig.life("ready_share", 0.2):
		noticed = AnimalRig.life("call_look", 1.4)
		_enter(State.LOOK, noticed)
		_look_to = 1.0
		calling = true
		return
	# A young one keeps close to its mother: it goes to her side now and then, and soon after she sets off.
	if mother != null and (_follow_soon or _rng.randf() < AnimalRig.life("follow_share", 0.35)):
		_follow_soon = false
		_follow()
		return
	# Now and then it lies down a while and looks about, more in the heat of the day; not on wet ground.
	var lies_down := maxf(AnimalRig.rest_at(hour), LOUNGE_SHARE if lounges else 0.0)
	if can_rest and (not posted or lounges) and rain <= 0.0 and _rng.randf() < lies_down:
		_enter(State.REST)
		return
	if posted:
		_look_to = _rng.randf_range(-1.0, 1.0)
		_enter(State.LOOK if _rng.randf() < POSTED_LOOKS else State.IDLE)
		return
	# By day and in the dry, now and then, its own trick: the same for one at large and one at home (owner, 22 Dec).
	if rain <= 0.0 and _rng.randf() < TRICK_SHARE and do_trick():
		return
	# Its day: lively in the cool of the morning, resting in the afternoon heat (AnimalRig.busy_at).
	var weights := rig.behaviour()
	var busy := AnimalRig.busy_at(hour)
	if _sheltering():
		busy *= AnimalRig.weather("lively", 1.0)   # (in the rain it stands about more)
	var lively := AnimalRig.lively()
	var total := 0.0
	for k in weights:
		total += float(weights[k]) * (busy if lively.has(k) else 1.0)
	var pick := _rng.randf() * maxf(total, 0.001)
	var next := "idle"
	for k in weights:
		pick -= float(weights[k]) * (busy if lively.has(k) else 1.0)
		if pick <= 0.0:
			next = str(k)
			break
	match next:
		"walk":
			_start_walk()
		"frolic":
			_start_walk(true)
		"graze", "peck":
			_enter(State.GRAZE)
		"look":
			_look_to = _rng.randf_range(-1.0, 1.0)
			_enter(State.LOOK)
		"flap":
			_enter(State.FLAP)
		"display":
			_enter(State.DISPLAY)
		_:
			_enter(State.IDLE)


func _enter(s: State, seconds := -1.0) -> void:
	state = s
	_sitting = false
	var d: Vector2 = DURATIONS[s]
	_left = seconds if seconds >= 0.0 else _rng.randf_range(d.x, d.y) * (_waits if s in WAITS else 1.0)
	# In the rain an animal standing about turns its tail to it (not one looking round at whoever tapped it).
	if _sheltering() and s != State.WALK and s != State.FROLIC and noticed <= 0.0:
		facing = signf(AnimalRig.weather("away", -1.0))


## At its place in the yard it does what the place is for: lies down, or drinks (eats), lifting its head between.
func _keep_habit() -> void:
	if offset.length() > ARRIVED:
		_target = Vector2.ZERO
		if absf(_target.x - offset.x) > 1.0:
			facing = signf(_target.x - offset.x)
		_enter(State.WALK)
	elif habit == "rest":
		_look_to = _rng.randf_range(-1.0, 1.0)
		_enter(State.REST if can_rest and rain <= 0.0 else State.LOOK)
	elif state == State.GRAZE or (hungry and habit == "eat"):   # (nothing in the trough: it looks about for its feed)
		_look_to = _rng.randf_range(0.0, 1.0)
		_enter(State.LOOK)
	else:
		_enter(State.GRAZE)


## Whether it is at its place in the yard, doing what the place is for.
func at_its_place() -> bool:
	return habit != "" and offset.length() <= ARRIVED and going == Vector2.ZERO


## Where it is walking to, from its home spot, in px (INF: it stays where it is).
func goes_to() -> Vector2:
	return _target if state in [State.WALK, State.FROLIC] else Vector2.INF


## It is lying down where it is already (a goat on its table, as its yard is first seen).
func lounge() -> void:
	if can_rest and not night:
		_enter(State.REST)
		pose.lie = 1.0


## It is at its place already, and settled there (a yard just seen).
func settle() -> void:
	offset = Vector2.ZERO
	if habit != "":
		_keep_habit()
	pose.lie = 1.0 if state == State.REST else 0.0


## It rains hard enough to go indoors from (AnimalRig.weather `shelter_from`), and it has a door to go in by.
func _wants_in() -> bool:
	# (out of the rain; and at night, one with a home's door goes in to sleep (owner, 15 Dec: no animal out at night,
	# the doors shut); one with a roost of its own, a pond's bird, sleeps there instead)
	return shelter_at.is_finite() and (rain >= AnimalRig.weather("shelter_from", 0.5)
		or called_in or (night and not roost_at.is_finite()))


## It rains hard enough for animals to mind (AnimalRig.weather `turn_from`).
func _sheltering() -> bool:
	return rain >= AnimalRig.weather("turn_from", 0.3)


func _start_walk(frolic := false) -> void:
	# A spot inside the wander ellipse, far enough away to be worth the walk; in a storm, close to home.
	var huddle := AnimalRig.weather("huddle", 1.0) if rain >= AnimalRig.weather("huddle_from", 2.0) else 1.0
	for attempt in 6:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf())
		var to := Vector2(cos(a) * range_px.x, sin(a) * range_px.y) * r * huddle
		if walk_ok.is_valid() and not walk_ok.call(offset, to):
			if attempt == 5:   # (nowhere it may go from here: it stays and looks about)
				_enter(State.LOOK)
				return
			continue
		if _norm(to - offset) >= MIN_WALK or attempt == 5:
			_target = to
			break
	if absf(_target.x - offset.x) > 1.0:
		facing = signf(_target.x - offset.x)
	_enter(State.FROLIC if frolic else State.WALK)


## A young one goes to its mother's side (a little to the left or right of her), as near as it may stray
## (AnimalRig.life `follow_reach`, of its wander range): it never leaves its own ground to reach her.
func _follow() -> void:
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var to := mother_from + mother.offset + Vector2(side * range_px.x * AnimalRig.life("follow_beside", 0.4), 0)
	var reach := AnimalRig.life("follow_reach", 1.5)
	if _norm(to) > reach:
		to *= reach / _norm(to)
	if walk_ok.is_valid() and not walk_ok.call(offset, to):
		_enter(State.LOOK)
		return
	_target = to
	if absf(_target.x - offset.x) > 1.0:
		facing = signf(_target.x - offset.x)
	_enter(State.WALK)


## Its mother has set off and it is standing about: it goes after her in a moment (AnimalRig.life
## `follow_delay`), not at once, as a young one looks up first.
func _watch_mother() -> void:
	if mother == null or _follow_soon or noticed > 0.0 or night:
		return
	if (mother.state == State.WALK or mother.state == State.FROLIC) and state in [State.IDLE, State.GRAZE, State.LOOK]:
		_follow_soon = true
		_left = minf(_left, _rng.randf_range(AnimalRig.life("follow_delay_min", 0.4),
			AnimalRig.life("follow_delay_max", 1.2)))


## At a spot of its round: it stands its rest there (the next of `tour_rests`, else a short pause), doing the next
## of `tour_acts` (grazing or rooting, looking about, sitting), else pecking or looking about.
func _rest_on_round() -> void:
	var rest: float = tour_rests.pop_front() if not tour_rests.is_empty() else _rng.randf_range(0.6, 1.6)
	var act: String = tour_acts.pop_front() if not tour_acts.is_empty() else ""
	if rest <= 0.0:
		_left = 0.0
		_enter(State.IDLE, 0.0)
		return
	match act:
		"sit":
			_enter(State.IDLE, rest)
			_sitting = true
		"trick":
			_enter(State.IDLE, rest)
			do_trick()
		"graze":
			_enter(State.GRAZE, rest)
		"look":
			_enter(State.LOOK, rest)
		_:
			_enter(State.GRAZE if is_bird() and _rng.randf() < TOUR_PECK else State.LOOK, rest)


## It is at a stop of its round already, and does `act` there for `seconds` (PoultryLife).
func rest_here(act: String, seconds: float) -> void:
	tour_rests = [seconds] as Array[float]
	tour_acts = [act] as Array[String]
	_rest_on_round()


## Off to the next spot of its tour at once.
func go_on() -> void:
	_left = 0.0


## Its time passes and nothing more: it stands where it is, awake, and whoever runs it says how (ZooLife: one in a
## room).
func stand_still(delta: float) -> void:
	state = State.IDLE
	_left = STILL_FOR
	update(delta)
	offset = Vector2.ZERO


## It stays where it is for `seconds`, facing `way` (radians), and does `act` there: "look", "graze", "flap" or none
## (StageActor: one that is carried between its walks).
func hold(act: String, seconds: float, way: float) -> void:
	posted = true
	tour.clear()
	face = way
	match act:
		"flap":
			_enter(State.FLAP, minf(seconds, HOLD_MOST))
		"look":
			_enter(State.LOOK, minf(seconds, HOLD_MOST))
		"graze":
			_enter(State.GRAZE, seconds)


## Does its family's trick (AnimalTrick) now, where it stands: whether it has one and is free to (awake, standing
## about, nothing else on its mind). `trick`: the one to do (YardLife's, which there is room for); none: any it knows.
func do_trick(trick := {}) -> bool:
	if trick.is_empty():
		trick = AnimalTrick.any_of(rig.family, _rng.randf())
	if trick.is_empty() or not _trick.is_empty() or noticed > 0.0 or not state in [State.IDLE, State.LOOK, State.GRAZE]:
		return false
	_trick = trick
	_trick_at = 0.0
	_enter(State.IDLE, float(trick["seconds"]) + TRICK_REST)
	return true


## Whether it only stands or lies about: no walk, no trick, nobody tapping it.
func at_rest() -> bool:
	return _trick.is_empty() and noticed <= 0.0 and state in [State.IDLE, State.LOOK, State.GRAZE, State.SLEEP, State.REST]


## Whether it is in the middle of its trick.
func in_trick() -> bool:
	return not _trick.is_empty()


func _play_trick(delta: float) -> void:
	if _trick.is_empty():
		return
	_trick_at += delta / float(_trick["seconds"])
	if _trick_at >= 1.0 or state != State.IDLE:   # (done; or tapped, or called away, in the middle of it)
		_trick = {}
		AnimalTrick.clear(pose)
		return
	AnimalTrick.pose_at(_trick, _trick_at, pose)


## A little hop (coming into or leaving a moment: HomeEvents), a bird's wings lifting with it.
func hop() -> void:
	_jump = JUMP_TIME
	if is_bird():
		pose.wing = maxf(pose.wing, STARTLED)


## One in a line (HomeEvents): it keeps `gap` behind its leader, on the way the leader goes, walking (or
## swimming) whenever it has fallen back, and standing to peck or look about while the leader stands. Each one
## follows the one ahead, so the line bends round as the leader turns ("queue" steering).
func _keep_behind() -> void:
	var ahead := leader_from + leader.offset
	var way := leader.going if leader.going != Vector2.ZERO else Vector2(leader.facing, 0.0)
	var behind := ahead - way.normalized() * gap
	if (behind - offset).length() > gap * BEHIND_SLACK:
		_target = behind
		if state != State.WALK:
			_enter(State.WALK, LINE_WALK)
			if absf(_target.x - offset.x) > 1.0:
				facing = signf(_target.x - offset.x)
		_left = LINE_WALK
	elif state == State.WALK and (_target - offset).length() <= ARRIVED:
		_enter(State.GRAZE if _rng.randf() < 0.5 else State.IDLE, _rng.randf_range(0.5, 1.2))


## Distance in units of the wander ellipse (1 = its edge).
func _norm(v: Vector2) -> float:
	return Vector2(v.x / maxf(range_px.x, 0.001), v.y / maxf(range_px.y, 0.001)).length()


func _walk(delta: float) -> void:
	var to := _target - offset
	if to.length() <= ARRIVED:
		going = Vector2.ZERO
		if state == State.FROLIC and _rng.randf() < FROLIC_AGAIN:
			_start_walk(true)  # and off again
		elif _to_shelter:
			_to_shelter = false
			indoors = _wants_in()
			_enter(State.IDLE)
		elif _to_roost:   # (at its roost asleep, at night; by its way in, or in from the rain, it carries on)
			_to_roost = false
			_enter(State.SLEEP if night and _target == roost_at else State.IDLE)
		elif not tour.is_empty() or not tour_rests.is_empty():
			_rest_on_round()
		else:
			_enter(State.IDLE, 0.0 if habit != "" else -1.0)
		return
	if pose.lie > LYING:   # (up on its feet first)
		_left += delta
		return
	# It goes at the pace of its legs: one cycle of them carries it one stride over the ground, whichever way
	# that is on the screen (a pixel up the screen is twice the ground of a pixel across), so its feet grip.
	# Slow while the legs blend in; standing to come round first when it faces the wrong way.
	going = to.normalized()
	var per_px := IsoProjection.ground_of(going).length()
	var stride := stride_on_ground()
	var speed := walk_speed()
	speed *= (FROLIC_SPEED if state == State.FROLIC else 1.0) * _flight_pace() * pace
	speed *= 1.0 - smoothstep(TURN_FREE, TURN_HOLD, _off_course)
	if leader != null:   # (fallen behind in a line: it hurries, as young ones do, up to CATCH_UP times its pace)
		speed *= clampf(to.length() / maxf(gap, 0.001), 1.0, CATCH_UP)
	var ground := minf(to.length() * per_px, speed * delta * maxf(pose.stride, 0.15))
	offset += going * ground / per_px
	pose.gait = fposmod(pose.gait + ground / stride, 1.0)


## Tiles a second it covers at an even walk.
func walk_speed() -> float:
	return stride_on_ground() * rig.num("speed", 10.0) * rig.scale / maxf(rig.cycle_length(), 0.001)


## A shake of its coat, once started (`shake()`), runs its course (`pose.shake` runs 0..1 through it). Nothing
## starts one on its own any more: the shakes now and then and after rain read as a shiver (owner, 4 Dec).
func _shake_coat(delta: float, _walking: bool) -> void:
	if _shake > 0.0:
		_shake = maxf(_shake - delta, 0.0)
		pose.shake = 1.0 - _shake / SHAKE_TIME if _shake > 0.0 else 0.0


## The ground one cycle of its legs covers, in tiles: what its body measured (`stride_tiles`), or, with no
## body, its rig's stride as drawn across the screen.
func stride_on_ground() -> float:
	if stride_tiles > 0.0:
		return stride_tiles
	return maxf(IsoProjection.ground_of(Vector2(rig.cycle_length(), 0)).length(), 0.001)


## Its body says how it stands to where it is going (Animal3D, every frame): `off` radians it still has to
## come round, and `feet` tiles the turn it just made carried its feet. It steps round on the spot as it
## turns, and `_walk` waits for it to face its way, so its feet never slide.
func turned(off: float, feet: float) -> void:
	_off_course = off
	if feet > 0.0:
		pose.gait = fposmod(pose.gait + feet / stride_on_ground(), 1.0)
		_shuffle = SHUFFLE_FOR


## How high a bounding animal is at `u` of its stride (0..1), 0 on the ground .. 1 at the top: it springs up
## and falls as a thrown thing does, then is down for the rest of the stride, gathering for the next (a ball
## bounces straight back up; a body does not).
static func bound(u: float, air := AIR) -> float:
	var t := fposmod(u, 1.0) / air
	return 4.0 * t * (1.0 - t) if t < 1.0 else 0.0


## Whether its going is a bounding one: a hopper's always, anyone's frolic.
func _bounds() -> bool:
	return _hops() or state == State.FROLIC


## Whether it hops wherever it goes (a rabbit), by the hop of its own file.
func _hops() -> bool:
	return rig.type == "hop"


func _flight_pace() -> float:
	if not _bounds():
		return 1.0
	if _hops():
		return HOP_AIR_PACE if pose.gait < HOP_AIR else HOP_LAND_PACE
	return AIR_PACE if pose.gait < AIR else LAND_PACE


func _ease_body(delta: float) -> void:
	var walking := state == State.WALK or state == State.FROLIC
	# (standing to come round, or stepping round on the spot, its legs take part of a stride)
	var stride_to := lerpf(1.0, SHUFFLE, smoothstep(TURN_FREE, TURN_HOLD, _off_course)) if walking else (
		SHUFFLE if _shuffle > 0.0 else 0.0)
	pose.stride = move_toward(pose.stride, stride_to, delta * STRIDE_EASE * nimble)
	var head_to := 0.0
	var look_to := 0.0
	match state:
		State.GRAZE:
			if is_bird():
				# Pecking: quick dips, a pause, more dips.
				var p := sin(pose.time * PECK_RATE * TAU + _phase)
				head_to = 1.0 if p > 0.35 else 0.15
			else:
				head_to = 1.0
			if at_its_place():
				head_to *= sip
		State.REST:
			look_to = sin(pose.time * REST_LOOKS * TAU * 0.5 + _phase) * REST_LOOK
		State.LOOK:
			look_to = _look_to
		State.WALK:
			look_to = 0.0
		State.SLEEP:
			# With a sleeping pose of its own, that pose places its head (a duck's on its back, a cow's by its
			# foreleg); without one (an animal built by code) it hangs its head low, as it always did.
			head_to = 0.0 if lies else SLEEP_HEAD
			if not night:
				_left = minf(_left, 0.5)   # (dawn: it wakes)
	var asleep := state == State.SLEEP and lies
	pose.sleep = move_toward(pose.sleep, 1.0 if asleep else 0.0, delta * (SLEEP_DOWN if asleep else SLEEP_UP))
	# (it comes round to stand as it means to lie, and then lies down)
	var down := state == State.REST and _shuffle <= 0.0
	pose.lie = move_toward(pose.lie, 1.0 if down else 0.0, delta * nimble * (LIE_DOWN if down else LIE_UP))
	var sat := _sitting and state == State.IDLE
	pose.sit = move_toward(pose.sit, 1.0 if sat else 0.0, delta * nimble / (SIT_DOWN if sat else SIT_UP))
	var rate := HEAD_DOWN_EASE if head_to > pose.head else HEAD_UP_EASE
	if is_bird():
		rate *= BIRD_HEAD  # a bird's head moves quicker than a cow's, though not in a blur
	pose.head = move_toward(pose.head, head_to, delta * rate)
	var look_ease := 4.0
	if _show > 0.0:
		# Showing off: the head tosses one way and the other, over whatever it was looking at.
		_show = maxf(_show - delta, 0.0)
		look_to = sin((1.0 - _show / SHOW_TIME) * TAU) * TOSS
		look_ease = TOSS_EASE
	if state == State.FLAP:
		look_to = FLAP_LOOK
	pose.look = lerpf(pose.look, look_to, 1.0 - exp(-delta * look_ease))
	_shake_coat(delta, walking)
	pose.jaw = 0.0
	if state == State.GRAZE and not is_bird():
		pose.jaw = sin(pose.time * 11.0) * pose.head
	elif state == State.REST and rig.values.get("cud", false):   # (lying down it chews, with a stop now and then)
		pose.jaw = sin(pose.time * CUD.x) * CUD.z * smoothstep(-0.3, 0.1, sin(pose.time * CUD.y + _phase))
	_beat_wings(delta)
	pose.display = move_toward(pose.display, 1.0 if state == State.DISPLAY else 0.0, delta * 2.5)
	if _jump > 0.0:
		_jump = maxf(_jump - delta, 0.0)
		var t := 1.0 - _jump / JUMP_TIME
		pose.hop = POKE_HOP * 4.0 * t * (1.0 - t)
	elif walking and _bounds():
		pose.hop = bound(pose.gait, HOP_AIR if _hops() else AIR) * pose.stride
	elif state == State.FLAP and not flying:
		pose.hop = maxf(WingBeat.push(pose.beat), 0.0) * pose.wing * BEAT_LIFTS
	else:
		pose.hop = move_toward(pose.hop, 0.0, delta * 6.0)


## Every winged animal beats its wings one way (WingBeat): drawn up tall it unfolds them, goes round a few slow beats
## and folds them away again; dashing about it only half opens them; in the air it beats faster.
func _beat_wings(delta: float) -> void:
	var open := 1.0 if state == State.FLAP else (RUNS_BEATING if state == State.FROLIC and is_bird() else 0.0)
	if state == State.FLAP and not flying and _left < WingBeat.SHUTS:
		open = 0.0   # (the last of its time: folding them)
	if pose.wing <= 0.0 and open > 0.0:
		pose.beat = WING_STARTS
	var over := WingBeat.OPENS if open > pose.wing else WingBeat.SHUTS
	pose.wing = move_toward(pose.wing, open, delta / over)
	pose.tall = move_toward(pose.tall, 1.0 if state == State.FLAP and open > 0.0 else 0.0, delta / over * 0.8)
	struck = false
	if pose.wing > 0.0:
		var was := pose.beat
		pose.beat = fposmod(pose.beat + delta * wing_rate * (WingBeat.FLIGHT if flying else 1.0), 1.0)
		struck = pose.wing > RUNS_BEATING and was < WingBeat.DOWN_SHARE and pose.beat >= WingBeat.DOWN_SHARE


func _idle_motions(delta: float) -> void:
	pose.breath = sin(pose.time * 2.1 + _phase)
	# Blink.
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink_left = BLINK_TIME
		_blink_in = _rng.randf_range(BLINK_EVERY.x, BLINK_EVERY.y)
	_blink_left = maxf(0.0, _blink_left - delta)
	pose.blink = sin(PI * _blink_left / BLINK_TIME) if _blink_left > 0.0 else 0.0
	if state == State.SLEEP:
		pose.blink = 1.0   # eyes shut
		pose.breath = sin(pose.time * SLEEP_BREATH + _phase)
	# Ear flick.
	_ear_in -= delta
	if _ear_in <= 0.0:
		_ear_left = EAR_TIME
		_ear_in = _rng.randf_range(EAR_EVERY.x, EAR_EVERY.y)
	_ear_left = maxf(0.0, _ear_left - delta)
	pose.ear = sin(PI * _ear_left / EAR_TIME) if _ear_left > 0.0 else 0.0
	# The tail sways gently, with a proper swish now and then (at flies).
	_swish_in -= delta
	if _swish_in <= 0.0:
		_swish_left = SWISH_TIME
		_swish_in = _rng.randf_range(SWISH_EVERY.x, SWISH_EVERY.y)
	_swish_left = maxf(0.0, _swish_left - delta)
	var swish := sin(PI * _swish_left / SWISH_TIME) if _swish_left > 0.0 else 0.0
	pose.tail = sin(pose.time * 1.4 + _phase) * 0.12 + swish * sin(pose.time * 10.0) * 0.45 \
		+ pose.stride * sin(pose.gait * TAU * 2.0) * 0.1
