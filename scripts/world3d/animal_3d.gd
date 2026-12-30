class_name Animal3D
extends Node3D
## An animal in 3D, built from its rig (data/animal_rigs.json, through AnimalRig) and moved every frame by
## the same AnimalBehaviour that drives the 2D animal: one mind, two bodies. A four-legged animal has a
## body, a neck and head that lower to graze, four legs with knees that walk a planted-foot gait, ears,
## eyes, a tail that swishes; a bird has two legs, a bobbing head, wings that open; rabbits hop, turtles
## paddle, bees hover. Proportions (and so babies' big heads and long legs) all come from the rig.
##
## Local space: the animal faces +x, up is +y, its left side is -z. Sizes are the rig's pixels (made for a
## 128-pixel tile) times PX, so a cow is a little over half a tile long.

## The moves asked for in every pose, looked up once a kind (`_slots`): an animal asked for them by name, a couple of
## dozen look-ups a pose.
enum Asked { HEAD, LOOK_LEFT, LOOK_RIGHT, BLINK, JAW, TAIL, BREATH, EAR, DISPLAY, SLEEP, SIT, REST, HOP, SHAKE, WING }

const PX := 1.9 / IsoProjection.PX_PER_UNIT    # rig pixels to world units (a cow is about a tile long, as in FarmVille)
const TURN_RATE := 4.4                          # how fast it turns to its way, at most (radians/s, a cow)..
const TURN_PULL := 6.5                          # ..slower the less there is left to turn (a second)..
const TURN_GATHER := 7.0                        # ..and it takes 1 / this of a second to get into the turn
const SHUFFLE_REACH := 0.1                      # its feet's travel for each radian it turns, as a share of its length
const FEET_SHARE := 0.06                        # of a file-made animal's height, from the ground up, that is its feet
## The two ways an animal stands when still: side-on to the camera, turned a little toward it (FarmVille's
## three-quarter view), facing screen right or screen left. 0 faces +x; screen right is +x -z (pi/4).
const REST_RIGHT := PI / 12.0
const REST_LEFT := PI * 17.0 / 12.0
const TURN_DONE := 0.004                        # radians: near enough
const SETTLE_RATE := 2.4                        # how fast it comes round to stand side-on (radians/s, a cow)
const LIE_TIP := 0.15                           # how far it tips onto its knees half way down (and up), radians..
const SITS_FIRST := ["dog", "rabbit"]           # ..but these lower their back end first
const LIE_BREATH := 0.5                         # how much deeper it breathes lying down
const REST_TURNS_LYING := 3                     # one lying down hardly moves: it is posed every this many frames
const STAND_IN_SWAY := 0.045                   # a stand-in's hips roll this much with each step (radians)
const SIT_DROP := 0.45                          # sat, its body drops this share of its leg..
const SIT_TILT := 0.44                          # ..and tips back this much (radians, about 25 degrees)
const SWIM_RATE := 2.6                          # a swimmer's bob, radians a second..
const SWIM_BOB := 0.05                          # ..this share of its body's height (twice it under way)..
const YOUNG_PADDLE := 2.3                       # ..a young one's this many times quicker..
const SWIM_WIGGLE := 0.14                       # ..its tail end wiggling this much (radians; a grown one a quarter)
const WATER_TILT := 0.5                         # a swimmer beating its wings leans back this much more than ashore..
const WATER_RISE := 0.75                        # ..rises this far (of a third of its height)..
const WATER_HIGH := 0.75                        # ..and keeps this much of each stroke's low end over the water
const YOUNG_FLOAT := 0.3                        # ..a young one this share of that
const FLOAT_SINK := 0.22                        # how much of its height is under the water when it swims (no file)
const WATERLINE := 0.74                         # where the water stands on a swimmer's file, of its back's height
const BROAD := 0.7                              # a back is this wide at the least, of the widest it is
const BACK_STEPS := 24                          # ..looked for in this many steps of its height
const FLOAT_EASE := 3.0                         # how fast it settles into the water or steps out (per second)
const DABBLE_EASE := 1.4                        # how fast a swimmer tips under to feed and comes up (per second):
                                                # it stays under for the whole of its feeding, as a duck does
const DABBLE_TIP := 1.15                        # radians a swimmer tips forward when it dabbles: head under, tail up
const CONTACT_SPREAD := 1.05                    # the contact shade reaches this far past the body

const CONTACT_LIFT := 0.012                     # just above the grass, so it never flickers into it
const SUN_HEIGHT := 0.6                         # of its body's height, the part whose shadow reaches (thin legs)
const BODY_TALL := 1.6                          # its body's height, of _r.y, standing on its legs (_leg)
const SUN_WIDTH := 0.95                         # its sun shade's width, of its body's half-length and half-width


## The animation budget: this many animals on screen are posed every frame; past it, each is posed every
## 2nd, 3rd or 4th frame in turn (round-robin, so the work is spread evenly), holding its pose between.
## The usual mobile budget is 10-20 fully animated characters; a mind thinks as its body is posed.
const FULL_RATE := 16
const MAX_STRIDE := 4
## Animals posed in one frame at most: a pan that brings a crowd into view at once (the stride is set by the frame
## before, when few were in view) posed 200 in one frame, a 242 ms stall on a PC; the rest wait a frame or two.
const POSES_MOST := FULL_RATE * 2
const POSE_STEP := 1.0 / 31.0     # one that walks or is carried in a show moves each frame, and is posed this far apart
const WAIT_MOST := 8              # ..but asks again after this many frames (it may be out of view by then)
const EVEN := 1.15               # so many more than usual may be posed in one frame (evened)
const DUE_EASE := 0.1            # how fast what is usual follows
const CATCH_UP := 4.0            # frames over which those who wait are caught up with
const REST_TURNS := 3             # ..and one standing about in a yard seen from afar is posed one turn in this many
const SHOWS := 1.0                # screen pixels: less than this nobody sees move (_turns_unseen)..
const REACH_EVERY := 3            # (of its points one in so many is measured, and this much added: measure_reach)
const REACH_SPARE := 1.05
const HARDLY_MOST := 3            # ..and turns waited for it at most, one less close up (HARDLY_NEAR pixels a tile):
const HARDLY_NEAR := 160.0        # what it does next may be quick, and is seen that much later
const THINK_UNSEEN := 6           # frames between two thoughts of a yard's animal off the screen's edge
const POSED_A_SECOND := 60.0
const PACE_EARLY := 0.3           # ..a screen a little short of twice that counts as twice
const PACE_MOST := 4
const SLOTS := 64                 # turns an animal's slot is taken from (strides up to this space them evenly)
const PENDING_MOST := 0.5         # seconds a late pose catches up at most (never a jump of seconds at once)
const STRIDES := "res://data/animal_strides.json"   # every kind's file_stride, kept (tools/animal_strides)
const NOSES := "res://data/animal_sleep.json"       # where each kind's nose is asleep (tools/animal_art's export)
const TALL_TILT := 0.3           # radians a bird tips up, its breast out, to beat its wings
const LIE := "rest"               # the move of a file that lies it down awake
# (in the order of Asked)
const ASKED: Array[String] = ["head", "look_left", "look_right", "blink", "jaw", "tail", "breath", "ear_flick",
	"display", SLEEP_MOVE, "sit", LIE, "hop", CoatTouch.SHAKE_A, "wing_flap"]   # not-ui
const HAIR_PPU := 32.0           # screen pixels a tile below which loose hair hangs still: it moves under a pixel
const MESH_MOVE := 1000           # in _file_shapes: from here up, a blend shape of the mesh (a long coat's shake)
const SLEEP_SWELL := 0.02          # how much a sleeper swells with each breath
const REARED := 0.8               # radians its body is tipped for its legs' `reared` and `bucked` moves in full
const BUCKED := 0.62              # (tools/animal_art: motion.REARED, BUCKED)
const LEG_SHARE := 0.3            # its leg, of its height (`_leg`)
const MIDDLE_HIGH := 0.55         # the middle of its body, of its height
const SLEEP_MOVE := "sleep"       # a file's sleeping pose (tools/animal_art: motion.asleep)   # not-ui
const ASLEEP := 0.85              # how far into its sleeping pose an animal counts as asleep (its "z z z" shows)
const SHAKE_ROLL := 0.2           # radians a short coat's body rolls each way as it shakes the rain off..
const SHAKE_TURNS := 4.0          # ..and how many times, to and fro
const BEE_BEAT_RATE := 60.0      # a file-made bee's wing beats (radians of the beat a second)..
const BEE_HOVER_RATE := 3.3      # ..and its slow bob in the air (as tools/animal_art's motion)
const BEE_HOVER := 0.4           # how high the bob goes, as a share of its body's height
const PICK_PAD := 0.04           # tiles added round an animal's body for a tap
const PICK_MIN := 0.14           # the least half-width of a tap box (a chick is still easy to tap)


## Animals are posed at least this many frames apart (the graphics quality's `pose_every`, Quality).
static var min_stride := 1
## Frames in one sixtieth of a second: at 120 frames a second an animal is still posed 60 times (half of them in one
## frame, half in the next), as it was at 60. Nobody sees more, and the farm glides under it at 120 all the same.
static var pace := 1
## Whether animals are posed at all: off, each stands as it is, still drawn (the phone benchmark turns it off for a
## moment to say what posing them costs the GPU: LoadBenchmark's `animals_posing`).
static var posing := true
static var _frame := -1          # the frame _seen counts
static var _seen := 0            # animals on screen so far this frame
static var _backs := {}           # animal id -> how high its file's back is (_back_of)
static var _sizes := {}           # animal id -> its file's length, height and width (_file_size)
static var _chests := {}            # id and height -> how far its chest reaches (chest_of)
static var _strides := {}         # animal id -> the ground one cycle of its file's walk covers (file_stride)
## The animals asleep in their sleeping pose just now (SleepMarks draws a "z z z" at each one's nose).
static var sleepers: Array[Animal3D] = []
static var _noses := {}           # animal id -> its nose asleep, in its model's own space (NOSES), read once
static var _walk_moves: Array[String] = []   # walk frame -> its move's name (walk_move)
static var _kept := {}            # animal id -> {"file": fingerprint, "stride": ..} (STRIDES, read once)

static var _seen_last := 0       # and last frame, which sets this frame's stride
static var in_water := true     # swimmers show in the water (Quality `water_mirror`)
static var _hair_seen := true    # the camera is near enough for loose hair to be seen moving (HAIR_PPU)
static var _eye_of: Camera3D      # the camera `sees` last measured, in which frame, from where and half its view
static var _eye_frame := -1
static var _eye := Transform3D()
static var _eye_half := Vector2.ZERO
static var _eye_px := 0.0         # ..and how many pixels a tile is there
static var _posed := 0           # animals posed so far this frame (at most `_most_now`)
static var _due := 0             # those whose turn came in this frame, and how many it is in a usual one
static var _due_usual := 0.0
static var _most_now := POSES_MOST
static var _behind := 0          # turns that came and are not posed yet


static var _templates := {}       # "id|size" -> the first animal built of it, never on screen (copied)
static var _calls_quiet_until := 0   # ticks (ms) before which no ready animal calls again (_call)
var rig: AnimalRig
## Its mind, owned and updated by FarmLife (told, when it is given, whether this model sleeps its own way).
var behaviour: AnimalBehaviour: set = _set_behaviour
var motion: AnimalMotion         # its body's weight: leaning, swaying, lagging, settling (3D only)
var heading := 0.0               # radians around +y; 0 faces +x

var home := Vector3.ZERO         # the tile centre it wanders around
var small := false               # its yard is seen from further off (BuildingFill): at rest it is posed less often
var calm := false                # its home is not among the nearest (YardTurns): the same, but less so
var housed := false              # it lives in a home's yard: its home's door has the one "z z z" (SleepMarks)

var drop := 0.0                  # height above the ground while dropping in (tweened by land())
var perch := 0.0                 # height it stands at over the ground (BuildingFill: a duck lodge's floor, its ramp)
var afloat := false              # it is on water (BuildingFill says so): it swims low and dabbles, not pecks
var float_share := 0.0           # how far it has settled into the water, 0..1
var dabble := 0.0                # how far a swimmer has tipped forward to feed, 0..1

var _body: Node3D
var _last := Vector3.ZERO
var _r := Vector3.ONE            # body half-sizes (length, height, width)

var _leg := 0.2
var _contact: Node3D             # where the soft shade on the grass right under it lies (drawn by ContactShades)
var _contact_size := Vector2.ONE  # its size on the ground
var _contact_strength := 1.0
var _shades: ContactShades        # the farm's batch of shades, and this animal's slot in it
var _shade_slot := -1
var _shade_at := Transform3D()   # where its shade was last put, how strong and in what sun: put again when one changes
var _shade_strength := -1.0
var _shade_sun := Vector3.ZERO
var _sun_slot := -1               # its sun shade's slot (where animals cast no real shadow: Quality animal_shadows)
var _walk_speed := 1.0           # its walking speed, in units a second
var _casting: MeshInstance3D     # its part that may cast a real shadow (the graphics level's `animal_shadows`)
var _slot := 0                   # its turn in the round-robin when posed less than every frame

var _spin := 0.0        # how fast it is turning, radians a second
var _lay := 0.0         # how far down it lay in the last pose
var _tricked := false   # its legs are in a trick's shape
var _wings_out := false # its wings are open, or were in the last pose
var _settled := false   # fast asleep, its bones as they lie: it only breathes (_breathe)
var _asleep_at := Vector3.ZERO
var _speed := 0.0                # how fast it goes (in walks) and how far round it has to come, as it last moved
var _turning := 0.0
var _wait_turns := 0             # frames it surely waits still for its turn
var _pending := 0.0              # time not yet posed (while waiting its turn)
var _hardly := 1                 # turns it may wait, moving as little as it does (_turns_unseen)
var _owed := false               # its turn came in a frame already full of poses (POSES_MOST): next frame, first
var _id := ""                    # its catalog id (for its file, AssetRegistry)
var _size := 1.0                 # how big it is drawn (smaller in a small yard)
var _file_mesh: MeshInstance3D   # made as a file: the mesh its moves pose (null when built)
var _file_bones: AnimalBones     # ..its bones, which most of its moves move (null: the file has none)
var _since := 0.0                 # seconds since it was last posed (its hair swings by it)
var _file_shapes := {}           # a move's name -> its number in _file_bones, or MESH_MOVE + its blend shape's
var _slots := PackedInt32Array() # the number of each of the moves asked for every pose (ASKED; -1: it has none)..
var _told := PackedFloat64Array()  # ..how much of each was last asked for (INF: never)..
var _walked := true               # its legs are in its walk, or were in the last pose
var _look := INF                  # ..and how far it looked about
var _walks := PackedInt32Array() # ..and of each walk frame's
var _walk_a := -1                # the two walk frames it was last between (their places in _walks)
var _walk_b := -1
var _body_at := Transform3D()    # where its body was last put..
var _faces := Vector3.INF        # ..and how it was last turned: a node is only told what changed
var _lies := false               # it has a way of lying down awake (LIE)
var _in_view := true             # the camera sees it (animate)
var _mirrored := false           # its image shows in the water it swims on (DecorMotion.swimmer)
var _deep := false               # it is among the `sleepers`
var _walk_frames := 0            # how many walk_NN moves the file has (the cycle is cut into that many)
var _shaking := 0.0               # how far through a shake of its coat it last was (AnimalPose.shake)
var _fluff: DustPuffs             # the tufts its shakes let go (made at its first shake)


## Real shadows from animals only where the graphics level allows (`animal_shadows`, high and up): below that
## the contact shade under each (ContactShades) grounds it, and the shadow pass skips a farm's worth of animals.
func _apply_shadow() -> void:
	if _casting != null:
		_casting.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(Quality.value("animal_shadows"))
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _enter_tree() -> void:
	_settled = false   # (its mesh let its bones go: posed whole once more)
	if not Quality.notifier.emitted.is_connected(_apply_shadow):
		Quality.notifier.emitted.connect(_apply_shadow)


func _exit_tree() -> void:
	if Quality.notifier.emitted.is_connected(_apply_shadow):
		Quality.notifier.emitted.disconnect(_apply_shadow)
	sleepers.erase(self)


## An animal of this kind standing at `at`, `size` times its kind's own size on the farm (ScaleGuide.animal_scale).
static func create(it: Dictionary, mind: AnimalBehaviour, at: Vector3, size := 1.0) -> Animal3D:
	var a := _from_template(it, size * ScaleGuide.animal_scale(str(it.get("id", ""))))
	a.behaviour = mind
	a.home = at
	a.position = at
	a._last = at
	a.heading = REST_LEFT if mind != null and mind.facing < 0.0 else REST_RIGHT
	a.motion = AnimalMotion.new(hash(str(it.get("id", ""))) + int(at.x * 97.0 + at.z * 31.0))
	# Its pace is its legs': a stride of ground for each cycle of them (and its mind walks it at that).
	var stride := a.stride()
	a._walk_speed = maxf(stride * a.rig.num("speed", 10.0) * a.rig.scale / maxf(a.rig.cycle_length(), 0.001), 0.001)
	if mind != null:
		mind.stride_tiles = stride
		mind.showy = bool(it.get("limited", false))
		mind.shakes = a._file_shapes.has(CoatTouch.SHAKE_A)
	a._slot = a.get_instance_id() % SLOTS
	a.rotation.y = a.heading
	return a


## A new animal of this kind and size: a copy of the one built first (TEMPLATES), sharing its skinned mesh, so a
## farm of 140 animals builds a few dozen, not 140 (each build merges and skins its parts: ~3 ms on a desktop,
## many times that on a phone). The build depends only on the rig, so every copy is the same as a fresh one.
static func _from_template(it: Dictionary, size: float) -> Animal3D:
	var key := "%s|%.3f" % [str(it.get("id", "")), size]
	if not _templates.has(key):
		var t := Animal3D.new()
		t.rig = AnimalRig.of(it) if is_equal_approx(size, 1.0) else AnimalRig.scaled(it, size)  # smaller in a small yard
		t._id = str(it.get("id", ""))
		t._size = size
		t._build()
		_templates[key] = t
	var template: Animal3D = _templates[key]
	var a := template.duplicate() as Animal3D
	a._take_parts_of(template)
	return a


## Lets the animals built to copy from go (at exit, with the other shared looks: Instancer.clear).
static func clear_templates() -> void:
	for t: Node in _templates.values():
		t.free()
	_templates.clear()


## Points this copy's part references at its own nodes (the same paths as in `t`) and copies `t`'s sizes.
func _take_parts_of(t: Animal3D) -> void:
	rig = t.rig
	_r = t._r
	_leg = t._leg
	_contact_size = t._contact_size
	_contact_strength = t._contact_strength
	_body = _mine(t, t._body)
	_contact = _mine(t, t._contact)
	_casting = _mine(t, t._casting)
	_file_mesh = _mine(t, t._file_mesh)
	_file_bones = t._file_bones.another() if t._file_bones != null else null
	_forget_told()
	_file_shapes = t._file_shapes
	_slots = t._slots
	_lies = t._lies
	_walks = t._walks
	_walk_frames = t._walk_frames
	_id = t._id
	_size = t._size
	_apply_shadow()


## This copy's node at the place `n` has in `t` (by child order: a copy's nodes get new names).
func _mine(t: Animal3D, n: Node) -> Node:
	if n == null:
		return null
	var steps: Array[int] = []
	var at := n
	while at != t:
		steps.push_front(at.get_index())
		at = at.get_parent()
	var out: Node = self
	for k in steps:
		out = out.get_child(k)
	return out


# ---------------------------------------------------------------- building


func _build() -> void:
	if not (AssetRegistry.has_model(_id) and _build_file()):
		_build_stand_in()   # (every animal is made as a file: docs/ASSETS.md; this shows only when one is missing)


## The stand-in for an animal whose file is missing (docs/ASSETS.md, "Every asset has a fallback"; CI fails on
## one): a plain rounded body of its rig's size and coat colour that still walks, hops and leans. Every animal was
## once built here in code, legs, head and all; all are files now (owner, 5 Dec: the code-built ones went).
func _build_stand_in() -> void:
	var b := rig.pair("body", Vector2(26, 14))
	_r = Vector3(_px(b.x), _px(b.y), _px(b.y) * 0.85)
	_leg = _px(rig.size("leg", 15.0))
	_body = Node3D.new()
	add_child(_body)
	_casting = ModelKit.ball(_body, Vector3.ZERO, 1.0, ModelKit.paint(rig.body_color), _r, true)
	_build_contact()
	_apply_shadow()


## An animal made as a file (tools/animal_art's export): its mesh, its bones and its moves as where each bone
## goes (AnimalBones; a long coat's shake alone is a blend shape), posed each frame from the same pose values as
## a built one (`_pose_file`). False when the file has no mesh to pose (the built animal is drawn instead).
func _build_file() -> bool:
	var model := AssetRegistry.instance(_id)
	var mi := _first_mesh(model) if model != null else null
	if mi == null or mi.mesh == null:
		if model != null:
			model.free()
		return false
	_body = Node3D.new()
	add_child(_body)
	model.scale = Vector3.ONE * _size
	_body.add_child(model)
	model.scene_file_path = ""   # (else a copy is made from the file again, with all that is let go of below)
	_file_mesh = mi
	CoatTouch.dress(mi, Game.item_data(_id))
	if BreedId.is_bred(_id):
		CoatLook.dress(mi, BreedId.kind_of(_id), BreedId.look_of(_id))
	_file_bones = AnimalBones.of(mi)
	_forget_told()
	if _file_bones != null:
		for k in _file_bones.moves.names.size():
			_file_shapes[_file_bones.moves.names[k]] = k
		if _file_bones.moves.reaches.is_empty():
			var kept := kept_reach(BreedId.kind_of(_id) if BreedId.is_bred(_id) else _id)
			if kept.size() == _file_bones.moves.names.size():
				_file_bones.moves.reaches = kept
	for k in mi.mesh.get_blend_shape_count():
		_file_shapes[String(mi.mesh.get_blend_shape_name(k))] = MESH_MOVE + k
	while _file_shapes.has(walk_move(_walk_frames)):
		_walks.append(int(_file_shapes[walk_move(_walk_frames)]))
		_walk_frames += 1
	for move in ASKED:
		_slots.append(int(_file_shapes.get(move, -1)))
	_lies = _file_shapes.has(LIE)
	var box := AnimalBones.box_of(mi)
	_r = box.size * 0.5 * _size
	_leg = box.size.y * _size * LEG_SHARE
	_r.y = box.size.y * _size * 0.35
	AnimalBones.lighten(mi)   # (before it is copied: _from_template)
	_casting = mi
	_apply_shadow()
	_build_contact()
	return true


## The ground one cycle of its legs covers, in tiles: its file's own walk, or the walk it is posed with.
func stride() -> float:
	var made := file_stride(_id) * _size if _file_mesh != null else 0.0
	return made if made > 0.0 else maxf(AnimalGait.STRIDE * _leg / AnimalGait.STANCE, 0.001)


func _set_behaviour(mind: AnimalBehaviour) -> void:
	behaviour = mind
	if mind != null:
		mind.lies = sleeps_its_own_way()
		mind.wing_rate = WingBeat.rate(length())


## Whether its model has a sleeping pose of its own (a file made with the `sleep` move).
func sleeps_its_own_way() -> bool:
	return _file_shapes.has(SLEEP_MOVE)


## Where its nose is in the world when it is asleep (its "z z z" rises from there), or Vector3.INF when its kind's
## is not known (NOSES: written with each animal's file).
func nose_asleep() -> Vector3:
	if _noses.is_empty():
		_noses = DataFile.read_optional(NOSES).get("noses", {})
	var at: Variant = _noses.get(_id)
	if not at is Array or (at as Array).size() != 3 or _file_mesh == null:
		return Vector3.INF
	return _file_mesh.global_transform * Vector3(float(at[0]), float(at[1]), float(at[2]))


## The ground one cycle of a file-made animal's walk covers, in tiles at full size (0 when it has no file or
## no walk): how far its feet reach back while they are down (the travel of its lowest points through the
## walk's moves), over the share of the cycle a foot is down. Once a kind: from data/animal_strides.json when it
## was measured from this very file (its fingerprint in data/art_versions.json), else measured now (reading
## every move of a file costs ~3 ms a kind, a fifth of opening the showcase).
static func file_stride(id: String) -> float:
	if not _strides.has(id):
		var kept := kept_stride(id)
		_strides[id] = kept if kept >= 0.0 else measure_stride(id)
	return _strides[id]


## The stride kept for kind `id` in STRIDES, or -1 when none is kept for its file as it is now.
static func kept_stride(id: String) -> float:
	return float(_kept_of(id).get("stride", -1.0))


## How far each of kind `id`'s moves carries any part of it, in its file's order and units (measure_reach); empty when
## none is kept for its file as it is now.
static func kept_reach(id: String) -> PackedFloat64Array:
	return str(_kept_of(id).get("reach", "")).split_floats(" ", false)


## What STRIDES keeps of kind `id`, if it was measured from its file as it is now.
static func _kept_of(id: String) -> Dictionary:
	if _kept.is_empty():
		_kept = DataFile.read_optional(STRIDES).get("strides", {})
		_kept[""] = {}   # (read once, even when empty)
	var e: Dictionary = _kept.get(id, {})
	var file := ArtVersion.file_of(id)
	return e if not file.is_empty() and str(e.get("file", "")) == file else {}


## Every kind drawn from an animal file (the kinds STRIDES keeps).
static func stride_kinds() -> Array[String]:
	var out: Array[String] = []
	for id: String in AssetRegistry.ids():
		if str(AssetRegistry.entry(id).get("budget", "")) == "animal" and AssetRegistry.has_model(id):
			out.append(id)
	out.sort()
	return out


## Kind `id`'s stride measured from its file (file_stride), as tools/animal_strides keeps it.
static func measure_stride(id: String) -> float:
	var stride := 0.0
	var model := AssetRegistry.instance(id) if AssetRegistry.has_model(id) else null
	var mi := _first_mesh(model) if model != null else null
	var moves := AnimalBones.moves_of(mi)
	if moves != null and mi.mesh is ArrayMesh and mi.mesh.get_surface_count() > 0:
		var hops := moves.names.find(ASKED[Asked.HOP]) >= 0
		stride = _feet_back(mi.mesh as ArrayMesh, moves, hops) / (1.0 if hops else AnimalGait.STANCE)
	if model != null:
		model.free()
	return stride


## How far each of kind `id`'s moves carries any point of it, at full strength (`_turns_unseen`), as
## tools/animal_strides keeps it: in the order of its file's moves, in its units.
static func measure_reach(id: String) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var model := AssetRegistry.instance(id) if AssetRegistry.has_model(id) else null
	var mi := _first_mesh(model) if model != null else null
	var moves := AnimalBones.moves_of(mi)
	if moves != null and mi.mesh is ArrayMesh and mi.mesh.get_surface_count() > 0:
		var arrays := (mi.mesh as ArrayMesh).surface_get_arrays(0)
		var built: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		for k in moves.names.size():
			var most := 0.0
			for v in range(0, built.size(), REACH_EVERY):
				most = maxf(most, moves.moved(built[v], bones, weights, v * 4, -1).distance_squared_to(
					moves.moved(built[v], bones, weights, v * 4, k)))
			out.append(snappedf(sqrt(most) * REACH_SPARE, 0.0001))
	if model != null:
		model.free()
	return out


## How far a walk carries the feet back under the body, in the middle of them all. A hopper's (`hops`) hold the ground
## only a part of its hop: how far they would go back over the whole of it, at the pace they do while they are down.
static func _feet_back(mesh: ArrayMesh, moves: AnimalBones.Moves, hops: bool) -> float:
	var arrays := mesh.surface_get_arrays(0)
	var built: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var steps: Array[int] = []
	for k in moves.names.size():
		if moves.names[k].begins_with(AnimalBones.WALK):
			steps.append(k)
	# (The feet: the lowest of the animal as it stands.)
	var stands := PackedVector3Array()
	var low := INF
	var high := -INF
	for k in built.size():
		stands.append(moves.moved(built[k], bones, weights, k * 4, -1))
		low = minf(low, stands[k].y)
		high = maxf(high, stands[k].y)
	var ground := low + (high - low) * FEET_SHARE
	var reaches: Array[float] = []
	for k in built.size():
		if stands[k].y > ground:
			continue
		var back := INF
		var fore := -INF
		var was := Vector3.INF
		for step in steps:
			var at := moves.moved(built[k], bones, weights, k * 4, step)
			back = minf(back, at.x)
			fore = maxf(fore, at.x)
			if hops and was.y <= ground and at.y <= ground and was.x > at.x:
				reaches.append((was.x - at.x) * steps.size())
			was = at
		if not hops:
			reaches.append(fore - back)
	reaches.sort()
	return reaches[reaches.size() >> 1] if not reaches.is_empty() and not steps.is_empty() else 0.0


## How long an animal made as a file is, nose to tail, and how wide, in tiles (zero when it has none); worked out once
## a kind.
static func file_ground(id: String) -> Vector2:
	var size := _file_size(id)
	return Vector2(size.x, size.z)


## A file's length, height and width as it stands (zero when there is none), measured once a kind.
static func _file_size(id: String) -> Vector3:
	if not _sizes.has(id):
		var model := AssetRegistry.instance(id) if AssetRegistry.has_model(id) else null
		var mi := _first_mesh(model) if model != null else null
		_sizes[id] = AnimalBones.box_of(mi).size if mi != null else Vector3.ZERO
		if model != null:
			model.free()
	return _sizes[id]


## How tall an animal made as a file is, before its size on the farm (0: it has no file).
static func file_height(id: String) -> float:
	return _file_size(id).y


## How far this kind reaches ahead of its middle below `height` (both against its file's size): its chest and
## forelegs, less than its head.
static func chest_of(id: String, height: float) -> float:
	var key := "%s|%.2f" % [id, height]
	if not _chests.has(key):
		var ahead := 0.0
		if AssetRegistry.has_model(id):
			var model := AssetRegistry.instance(id)
			var mi := _first_mesh(model) if model != null else null
			if mi != null:
				var box := AnimalBones.box_of(mi)
				var raw := mi.mesh.get_aabb()
				var per := box.size / raw.size   # (a file's own units to its size on the farm)
				for k in mi.mesh.get_surface_count():
					for v: Vector3 in mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
						if (v.y - raw.position.y) * per.y < height:
							ahead = maxf(ahead, box.position.x + (v.x - raw.position.x) * per.x)
			if model != null:
				model.free()
		_chests[key] = ahead
	return _chests[key]


static func _first_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var m := _first_mesh(c)
		if m != null:
			return m
	return null


## Poses a file-made animal: its walk frames blended by gait and stride, head down, looking about, blinking, tail
## and breath, each a blend shape weighted by the pose value; the body's springs (lean, squash, hop) move the
## whole model, as they move a built one.
func _pose_file(p: AnimalPose) -> void:
	if _settled and p.sleep >= 1.0 and p.blink >= 1.0:
		_breathe(p)
		return
	var shakes := _slots[Asked.SHAKE] >= 0
	if shakes:
		_pose_shake(p.shake)
	var frames := maxi(_walk_frames, 1)
	var at := fposmod(p.gait, 1.0) * frames
	var k0 := int(at) % frames
	var k1 := (k0 + 1) % frames
	var f := at - floorf(at)
	# On water it glides (owner, 17 Dec: not the walk's waddle on the water): its legs paddle unseen under the
	# surface, its body keeps level, and it only bobs, a young one quicker with a little wiggle of its tail end.
	var swim := float_share
	var still := 1.0 - swim
	var walks := p.stride * still
	if _walk_frames > 0 and (walks != 0.0 or _walked):
		_walked = walks != 0.0   # (once more as it stands, to put its legs back)
		if _walk_a >= 0 and _walk_a != k0 and _walk_a != k1:
			_ask(_walks[_walk_a], 0.0)
		if _walk_b >= 0 and _walk_b != k0 and _walk_b != k1:
			_ask(_walks[_walk_b], 0.0)
		_walk_a = k0
		_walk_b = k1
		_ask(_walks[k0], ((1.0 - f) if k0 != k1 else 1.0) * walks)
		if k0 != k1:
			_ask(_walks[k1], f * walks)
	# (most of these stand as they were from one pose to the next: only what changed is asked for)
	var head := smoothstep(0.0, 1.0, p.head)
	var nods := head if p.head >= 0.0 else p.head   # (below 0: held high)
	if nods != _told[Asked.HEAD]:
		_tell(Asked.HEAD, nods)
	var look := clampf(p.look + motion.head_yaw * 0.8, -1.0, 1.0)
	if look != _look:
		_look = look
		_tell(Asked.LOOK_LEFT, maxf(look, 0.0))
		_tell(Asked.LOOK_RIGHT, maxf(-look, 0.0))
	if p.blink != _told[Asked.BLINK]:
		_tell(Asked.BLINK, p.blink)
	# (chewing: grazing, or its cud lying down)
	var chews := maxf(p.jaw, 0.0) * maxf(head, p.lie)
	if chews != _told[Asked.JAW]:
		_tell(Asked.JAW, chews)
	_ask(_slots[Asked.TAIL], clampf(p.tail + motion.tail, -1.0, 1.0))
	_ask(_slots[Asked.BREATH], p.breath * (0.5 + LIE_BREATH * p.lie))
	if p.ear != _told[Asked.EAR]:
		_tell(Asked.EAR, p.ear)
	if p.display != _told[Asked.DISPLAY]:
		_tell(Asked.DISPLAY, p.display)
	if p.sleep != _told[Asked.SLEEP]:
		_tell(Asked.SLEEP, p.sleep)
	var sat := smoothstep(0.0, 1.0, p.sit)
	if sat != _told[Asked.SIT]:
		_tell(Asked.SIT, sat)
	var lies := smoothstep(0.0, 1.0, p.lie)
	if lies != _told[Asked.REST]:
		_tell(Asked.REST, lies)
	if p.lie >= 1.0 and _lay < 1.0:
		motion.press(1.0)   # (down: its weight settles)
	_lay = p.lie
	if p.in_trick or _tricked:
		_tricked = p.in_trick   # (once more after its trick, to put its legs back)
		for part: String in ["crouch", "fore", "hind", "kick"]:
			_shape(part, float(p.get(part)))
		_shape("reared", maxf(p.rear, 0.0) / REARED)   # (tipped back or forward, the legs it stands on stay upright)
		_shape("bucked", maxf(-p.rear, 0.0) / BUCKED)
	var deep := p.sleep >= ASLEEP
	if deep != _deep:
		_deep = deep
		if deep:
			sleepers.append(self)
		else:
			sleepers.erase(self)
	var bug := rig.type == "bug"
	# A bee's wings beat all the time; a bird's open as it flaps.
	if bug:
		_ask(_slots[Asked.WING], 0.5 + 0.5 * sin(p.time * BEE_BEAT_RATE))
	elif p.wing > 0.0 or _wings_out:
		var round_at := WingBeat.at(p.beat)
		var open := smoothstep(0.0, 1.0, p.wing)
		if float_share > 0.0:
			var kept := round_at[2] * float_share * WATER_HIGH
			round_at[1] += kept
			round_at[2] -= kept
		for k in WingBeat.MOVES.size():
			_shape(WingBeat.MOVES[k], round_at[k] * open)
		_wings_out = p.wing > 0.0
	var lift := 0.0
	if _slots[Asked.HOP] >= 0:
		_ask(_slots[Asked.HOP], p.hop)   # (the hop's own shape lifts it and tucks its legs)
	else:
		lift = p.hop * _leg * 0.8
	if bug:
		lift += sin(p.time * BEE_HOVER_RATE) * _r.y * BEE_HOVER
	var paddle := SWIM_RATE * (YOUNG_PADDLE if rig.young else 1.0)
	var going := clampf(p.stride, 0.0, 1.0)
	lift += swim * sin(p.time * paddle) * _r.y * SWIM_BOB * (1.0 + going)
	var wiggle := swim * going * sin(p.time * paddle * 2.0) * (SWIM_WIGGLE if rig.young else SWIM_WIGGLE * 0.25)
	lift -= sat * _leg * SIT_DROP   # (sat: rear down, front up, as one tilt of the body)
	lift += p.tall * float_share * _r.y * WATER_RISE   # (beating its wings it stands up out of the water)
	lift += p.sleep * float_share * _lies_down()   # (asleep on the water a bird floats on as it was, not under)
	var turned := Vector3(motion.roll * still + (0.0 if shakes else shake_roll(p.shake)), wiggle,
		motion.pitch + sat * SIT_TILT + _kneels(p.lie)
		+ p.tall * TALL_TILT * (1.0 + float_share * WATER_TILT))   # (more: front up)
	var body := Transform3D(Basis.from_euler(turned), Vector3(0, lift, 0))
	body.basis = body.basis.scaled_local(Vector3(1.0 + motion.squash * 0.6, 1.0 - motion.squash,
		1.0 + motion.squash * 0.6))
	if p.in_trick:
		body = _trick_place(p) * body
	if body != _body_at:
		_body_at = body
		_body.transform = body
	if _file_bones != null:
		_file_bones.pose(_file_mesh, transform * body, _since, _hair_seen)
	_settled = p.sleep >= 1.0 and p.blink >= 1.0 and float_share in [0.0, 1.0] and not p.in_trick \
		and (_file_bones == null or _file_bones.hair_at_rest())
	_asleep_at = body.origin


## How far it is tipped part way (`lie`, 0..1) down or up: a grazer goes down on its knees and then lets its back end
## down, and gets up back end first, so either way it is its front that is low; a dog sits before it lies down.
func _kneels(lie: float) -> float:
	return sin(PI * lie) * LIE_TIP * (1.0 if rig.family in SITS_FIRST else -1.0) if lie > 0.0 and lie < 1.0 else 0.0


## Turns it toward `want` by at most `rate` radians a second for `delta` seconds: it gathers into the turn, and eases
## out of it as it comes round (at one even rate it turned like a turntable: owner, 23 Dec). Returns what is left.
func _come_round(want: float, rate: float, delta: float) -> float:
	var left := angle_difference(heading, want)
	rate *= behaviour.nimble if behaviour != null else 1.0
	_spin = move_toward(_spin, clampf(left * TURN_PULL, -rate, rate), rate * TURN_GATHER * delta)
	var by := _spin * delta
	if absf(left) < TURN_DONE or (absf(by) >= absf(left) and signf(by) == signf(left)):
		heading = wrapf(want, 0.0, TAU)
		_spin = 0.0
		return 0.0
	heading = wrapf(heading + by, 0.0, TAU)
	return left - by


## Fast asleep nothing of it moves but its breath, so its bones are left as they lie and only its body's size (and on
## the water its height) is touched: a tenth of a pose, and at night most of the farm sleeps (owner, 22 Dec).
func _breathe(p: AnimalPose) -> void:
	_body_at = Transform3D(Basis(), Vector3.INF)   # (put afresh once it wakes)
	_body.scale = Vector3(1.0, 1.0 + p.breath * SLEEP_SWELL, 1.0 + p.breath * SLEEP_SWELL * 0.5)
	if float_share > 0.0:
		_body.position.y = _asleep_at.y + sin(p.time * SWIM_RATE * 0.5) * _r.y * SWIM_BOB * float_share


## How far its body comes down as it lies down to sleep (its file's sleeping pose), in tiles.
func _lies_down() -> float:
	var k: int = _file_shapes.get(SLEEP_MOVE, -1)
	if k < 0 or k >= MESH_MOVE or _file_bones == null:
		return 0.0
	var body := _file_bones.moves.where[k].find(0)   # (bone 0 is the body)
	return maxf(-_file_bones.moves.change[k][body * AnimalBones.AXES + 3].y, 0.0) * _size if body >= 0 else 0.0


## The point its body tips about in `move` ("reared": its hind hips, "bucked": its shoulders), which that move turns
## its standing legs about the other way: so they stay upright, their feet on the ground (owner, 22 Dec). Read from
## the move itself, once a kind.
func _hips(move: String) -> Vector3:
	var k: int = _file_shapes.get(move, -1)
	if k < 0 or k >= MESH_MOVE or _file_bones == null:
		return Vector3.ZERO
	var moves := _file_bones.moves
	if not moves.hips.has(move):
		moves.hips[move] = Vector3.ZERO
		for j in moves.where[k].size():
			# (a leg turned about a point: the one place its change leaves where it was)
			var x := moves.change[k][j * AnimalBones.AXES]
			var y := moves.change[k][j * AnimalBones.AXES + 1]
			var by := moves.change[k][j * AnimalBones.AXES + 3]
			var det := x.x * y.y - y.x * x.y
			var turned := absf(x.x - y.y) < 0.001 and absf(x.y + y.x) < 0.001   # (a turn, not a leg kicked out)
			if turned and absf(det) > 0.0001 and signf(x.y) == (-1.0 if move == "reared" else 1.0):
				moves.hips[move] = Vector3((-by.x * y.y + by.y * y.x) / det, (-by.y * x.x + by.x * x.y) / det, 0.0)
				break
	return (moves.hips[move] as Vector3) * _size


## Where a trick (AnimalTrick) puts its whole body, over how it stands: off the ground, turned round, reared about
## its hind hips or tipped up over its shoulders, rolled over onto the ground beside it, swollen or pressed.
func _trick_place(p: AnimalPose) -> Transform3D:
	var tall := _leg / LEG_SHARE
	var turn := Basis(Vector3.UP, p.spin * TAU) * Basis(Vector3.BACK, p.rear) * Basis(Vector3.RIGHT, p.tumble)
	var hips := _hips("reared" if p.rear > 0.0 else "bucked") if p.rear != 0.0 else Vector3.ZERO
	var at := Basis(Vector3.UP, p.spin * TAU) * (hips - Basis(Vector3.BACK, p.rear) * hips)
	if p.rear != 0.0:
		# (its legs' turn is blended in along a straight line, not round an arc: part way they come out a little short
		# and behind the turn, so the body is let down by as much and no foot leaves the ground)
		var full := REARED if p.rear > 0.0 else BUCKED
		var part := absf(p.rear) / full
		var leg := Vector2(1.0 - part + part * cos(full), part * sin(full)).rotated(-absf(p.rear))
		at += Basis(Vector3.UP, p.spin * TAU) * Vector3(signf(p.rear) * leg.y * hips.y, (leg.x - 1.0) * hips.y, 0.0)
	# (rolled over, its middle comes down from its standing height to half its width, and it lies there)
	var middle := tall * MIDDLE_HIGH
	var over := absf(sin(p.tumble))
	at += turn * Vector3(0, -middle, 0) + Vector3(0, lerpf(middle, _r.z, over), 0) if p.tumble != 0.0 else Vector3.ZERO
	at.y += p.lift * tall
	var wide := (1.0 + p.puff) * (1.0 + p.press * 0.5)
	return Transform3D(turn * Basis.from_scale(Vector3(wide, (1.0 + p.puff) * (1.0 - p.press), wide)), at)


## What walk frame `k`'s move is called in a file (worked out once each: an animal asks for all of them a frame).
static func walk_move(k: int) -> String:
	while _walk_moves.size() <= k:
		_walk_moves.append("%s%02d" % [AnimalBones.WALK, _walk_moves.size()])
	return _walk_moves[k]


## A short coat's shake (one whose file has no shake of its own: the rain shaken off, AnimalBehaviour): its body
## rolls to and fro about its length, `through` 0..1, nothing at the start and the end.
static func shake_roll(through: float) -> float:
	return sin(through * TAU * SHAKE_TURNS) * SHAKE_ROLL * sin(clampf(through, 0.0, 1.0) * PI)


## A long coat's shake: the file's two shake moves in turn, and a little fluff let go as it starts.
func _pose_shake(through: float) -> void:
	var turn := CoatTouch.shake_weights(through)
	_shape(CoatTouch.SHAKE_A, turn.x)
	_shape(CoatTouch.SHAKE_B, turn.y)
	if through > 0.0 and _shaking <= 0.0 and is_inside_tree():
		if _fluff == null:
			_fluff = DustPuffs.new()
			_fluff.top_level = true   # (the tufts fall where they were let go, not carried along)
			add_child(_fluff)
			_fluff.global_transform = Transform3D.IDENTITY
		CoatTouch.shed(_fluff, global_position, _r, Color(str(Game.item_data(_id).get("color", "#ffffff"))))
	_shaking = through


## Nothing has been asked of its bones yet.
func _forget_told() -> void:
	_told.resize(ASKED.size())
	_told.fill(INF)
	_look = INF


## Asks for `weight` of the move `what` (Asked), and keeps that it was asked.
func _tell(what: Asked, weight: float) -> void:
	_told[what] = weight
	_ask(_slots[what], weight)


## Asks for `weight` of the move with this number (`_slots`; nothing for -1).
func _ask(k: int, weight: float) -> void:
	if k < 0:
		return
	if k >= MESH_MOVE:
		_file_mesh.set_blend_shape_value(k - MESH_MOVE, weight)
	else:
		_file_bones.want(k, weight)


## Asks for `weight` of the file's move `move` (nothing when the file has none of that name).
func _shape(move: String, weight: float) -> void:
	var k: int = _file_shapes.get(move, -1)
	if k >= MESH_MOVE:
		_file_mesh.set_blend_shape_value(k - MESH_MOVE, weight)
	elif k >= 0:
		_file_bones.want(k, weight)


## How big it is drawn, its kind's own scale counted in (what a height in its file is multiplied by).
func drawn_size() -> float:
	return _size


## Whether it stands as it was posed, its next turn still some frames off.
func waits() -> bool:
	return _wait_turns > 0


## Poses it this frame if it's on screen and its turn has come (the animation budget, FULL_RATE): owners
## call this every frame instead of update(). `think`: its mind takes its step then too (a yard's animals: what one
## decides between two poses nobody sees, and a full home has a dozen).
func animate(delta: float, cam: Camera3D, think := false, now := -1.0) -> void:
	if not posing:
		return
	var f := Engine.get_process_frames()
	# (in view, and its turn is some frames off: only its time goes on. One that leaves the view meanwhile is still counted
	# among those seen, for WAIT_MOST frames at most)
	if _wait_turns > 0 and f == _frame:
		_wait_turns -= 1
		_seen += 1
		_pending += delta
		return
	_wait_turns = 0
	_in_view = cam == null or sees(cam, global_position, _r.x + _r.y * BODY_TALL)
	if not _in_view:
		_pending = _pending + delta if think else 0.0
		if think and (f + _slot) % (THINK_UNSEEN * pace) == 0:
			behaviour.update(_pending)
			_pending = 0.0
		elif now >= 0.0 and behaviour != null and (f + _slot) % (THINK_UNSEEN * pace) == 0:
			behaviour.catch_up(now)
			_stand()
		return
	if f != _frame:
		_frame = f
		_hair_seen = cam == null or cam.get_viewport().get_visible_rect().size.y >= cam.size * HAIR_PPU
		_seen_last = _seen
		_seen = 0
		_most_now = evened(_due, _posed)
		_due_usual = lerpf(_due_usual, _due, DUE_EASE)
		_due = 0
		_posed = 0
	_seen += 1
	_pending += delta
	var turn := stride_for(_seen_last)
	var rests := _hardly
	if (small or calm) and think and behaviour.at_rest():
		rests = maxi(rests, REST_TURNS if small else YardTurns.calm_turns)
	elif behaviour != null and behaviour.pose.lie >= 1.0:
		rests = maxi(rests, REST_TURNS_LYING)
	turn *= rests
	var into := (f + _slot) % turn
	if into != 0 and not _owed:
		_wait_turns = mini(turn - into - 1, WAIT_MOST)
		return
	_due += int(not _owed)
	if _posed >= _most_now:
		_owed = true   # (its turn came in a crowded frame: posed in a coming one, before its next turn)
		return
	_posed += 1
	_owed = false
	if think:
		behaviour.update(_pending)
	elif now >= 0.0 and behaviour != null:
		behaviour.catch_up(now)
	var was := position
	var faced := heading
	var stood := _body_at
	var by := minf(_pending, PENDING_MOST)
	update(by)
	_hardly = _turns_unseen(was, faced, stood, by, stride_for(_seen_last) * delta)
	_pending = 0.0


## How many turns, each of `a_turn` seconds, it may wait till it is posed again: as many as it takes, moving on as it
## just did (from `was`, facing `faced`, its body at `stood`, `by` seconds ago), before any of it has gone SHOWS pixels
## on the screen. One that only breathes and swishes its tail was posed sixty times a second, moving a tenth of a pixel
## each (30 Dec).
func _turns_unseen(was: Vector3, faced: float, stood: Transform3D, by: float, a_turn: float) -> int:
	if _eye_px <= 0.0 or by <= 0.0 or _file_bones == null:
		return 1
	if _shaking > 0.0:   # (a long coat's shake is its mesh's, not its bones')
		return 1
	var most := HARDLY_MOST if _eye_px < HARDLY_NEAR else HARDLY_MOST - 1
	if _settled:
		return most
	var gone := position.distance_to(was) + absf(angle_difference(faced, heading)) * _r.x + _file_bones.shifted * _size \
		+ _body_at.origin.distance_to(stood.origin) + _body_at.basis.x.distance_to(stood.basis.x) * _r.x \
		+ _body_at.basis.y.distance_to(stood.basis.y) * (_leg + _r.y * 2.0)
	return clampi(int(SHOWS * by / maxf(gone * _eye_px * a_turn, 0.0001)), 1, most)


## Just past the view's edge: it stands where its mind has it and faces its way, unposed, so that scrolling to it never
## finds it a step behind, hopping into place.
func _stand() -> void:
	if afloat:
		return
	position = home + IsoProjection.ground_of(behaviour.offset) + Vector3(0, drop + perch, 0)
	_last = position
	var way := IsoProjection.ground_of(behaviour.going)
	if way.length() > 0.0:
		heading = atan2(-way.z, way.x)
		behaviour.turned(0.0, 0.0)


## Measures `cam`'s view for `sees`: asked again in a frame whose view has changed since it was measured.
static func look_from(cam: Camera3D) -> void:
	_eye_of = cam
	_eye_frame = Engine.get_process_frames()
	_eye = cam.get_camera_transform().affine_inverse()
	var view := cam.get_viewport().get_visible_rect().size
	_eye_half = Vector2(cam.size * view.x / maxf(view.y, 1.0), cam.size) / 2.0
	_eye_px = view.y / maxf(cam.size, 0.001)


## Whether `cam` sees anything of what stands at `at` and reaches `reach` tiles about it (the middle of a cow just off
## the screen leaves half of her on it); `tall`: how much of that reach shows up the screen (ground lies at a slant:
## IsoProjection.PITCH). Measured against the view itself, once a frame for all that ask.
static func sees(cam: Camera3D, at: Vector3, reach: float, tall := 1.0) -> bool:
	if cam.projection != Camera3D.PROJECTION_ORTHOGONAL:
		return cam.is_position_in_frustum(at)
	if _eye_of != cam or _eye_frame != Engine.get_process_frames():
		look_from(cam)
	var p := _eye * at
	return absf(p.x) <= _eye_half.x + reach and absf(p.y) <= _eye_half.y + reach * tall


## Whether its wings struck the water since this was last asked, where it can be seen (BuildingFill: a splash). Told
## once a stroke: it thinks only one frame in a few, and its stroke would else be read on each of those between.
func take_stroke() -> bool:
	var hit := behaviour.struck and afloat and _in_view and visible
	behaviour.struck = false
	return hit


## How many frames apart each animal is posed when `seen` are on screen: every frame for up to FULL_RATE, then
## spaced to MAX_STRIDE; past that (a crowd of more than POSES_MOST * MAX_STRIDE) further still, so a frame is
## never asked to pose more than POSES_MOST (a cap alone left the end of the list unposed in a big herd). Those are
## frames of a sixtieth of a second: on a faster screen as many more go between (`pace`).
static func stride_for(seen: int) -> int:
	var most := maxi(MAX_STRIDE, ceili(float(seen) / POSES_MOST))
	return clampi(maxi(ceili(float(seen) / FULL_RATE), min_stride), 1, mini(most, SLOTS)) * pace


## How many may be posed in the coming frame, after one in which `due` more had their turn and `posed` were posed:
## about as many as in any other, so that turns which happen to come together are spread over the next frames and no
## frame is a slow one; more when some wait already, and never fewer than the budget (a crowd that comes into view).
static func evened(due: int, posed: int) -> int:
	_behind = maxi(_behind + due - posed, 0) if posed >= _most_now else 0   # (room was left: nobody waits any more)
	var most := ceili(float(POSES_MOST) / pace)
	var least := mini(ceili(float(FULL_RATE) / pace), most)
	return clampi(ceili(_due_usual * EVEN + float(_behind) / CATCH_UP) + 1, least, most)


## Starts the count of turns anew, as if `usual` came in most frames and `most` may be posed in this one (tests).
static func count_anew(usual := 0.0, most := POSES_MOST) -> void:
	_due_usual = usual
	_most_now = most
	_behind = 0


## Takes the pace of the screen (`pace`): asked each frame by what poses them.
static func keep_pace() -> void:
	if DisplayServer.get_name() != "headless":   # (nothing is shown: tests and probes run frames as fast as they go)
		pace = pace_at(Engine.get_frames_per_second())


## How many frames of a farm drawn `fps` times a second make one of an animal's (POSED_A_SECOND): 1 up to 100 or so, 2
## at 120 and 144.
static func pace_at(fps: float) -> int:
	return clampi(floori(fps / POSED_A_SECOND + PACE_EARLY), 1, PACE_MOST)


## A soft dark patch on the grass under the body, a little longer than it, so the animal stands on the
## farm (ambient occlusion; the sun's shadow falls separately, and moves with the time of day).
## The contact shade: a marker that moves with the animal; the shade itself is a slot in the farm's batch
## (ContactShades), so all the animals' shades are one draw.
func _build_contact() -> void:
	_contact_size = Vector2(_r.x * 2.0 * CONTACT_SPREAD, maxf(_r.z, _r.x * 0.45) * 2.0 * CONTACT_SPREAD)
	_contact = Node3D.new()
	_contact.position.y = CONTACT_LIFT
	add_child(_contact)


## Puts this animal's shade where its marker is (hidden while the animal is), taking a slot on first use.
func _push_shade() -> void:
	if _contact == null or not _contact.is_inside_tree():
		return
	if _shades == null:
		_shades = ContactShades.of(self)
		_shade_slot = _shades.take()
		_shade_strength = -1.0
	# (flat whatever the animal does: a dabbling swan's shade tipped up with it, a dark streak over its pond)
	var lies := _contact.global_transform
	var shown := _contact.is_visible_in_tree()
	var strength := _contact_strength if shown else 0.0
	var sun := ContactShades.sun_cast * ContactShades.sun_light
	if lies == _shade_at and strength == _shade_strength and sun == _shade_sun:
		return   # (it stands where it stood, in the same light)
	var way := lies.basis.x
	var flat := Basis(Vector3.UP, atan2(-way.z, way.x)).scaled_local(lies.basis.get_scale())
	var size := flat.scaled(Vector3(_contact_size.x, 1.0, _contact_size.y))
	if _shades.put(_shade_slot, Transform3D(size, lies.origin), strength):
		_shade_at = lies
		_shade_strength = strength
		_shade_sun = sun
	_push_sun_shade(shown)


## Where animals cast no real shadow (Quality animal_shadows off: mid and low, most phones), a shade on the
## side away from the sun as long as the animal is tall at this hour (ContactShades.sun_cast), so it stands in
## the same light as the trees and buildings beside it; none at night, under cloud, or with real shadows on.
func _push_sun_shade(shown: bool) -> void:
	var strength := ContactShades.sun_light * _contact_strength
	if bool(Quality.value("animal_shadows")) or not shown or rig.type == "bug":
		strength = 0.0
	if _sun_slot < 0:
		if strength <= 0.0:
			return
		_sun_slot = _shades.take()
	var k := global_transform.basis.get_scale().x   # (a yard's smaller animals)
	var tall := (_leg + _r.y * BODY_TALL) * k        # (its height: legs and body, rig-made or file-made alike)
	var along := ContactShades.sun_cast * tall * SUN_HEIGHT
	var reach := along.length()
	var dir := along / reach if reach > 0.001 else Vector3.BACK
	var side := Vector3(-dir.z, 0.0, dir.x)
	var width := (_r.x + _r.z) * SUN_WIDTH * k   # (its body, from whichever side the sun is on)
	var basis := Basis(dir * (width + reach), Vector3.UP, side * width)
	_shades.put_sun(_sun_slot, Transform3D(basis, _contact.global_position + along * 0.5), strength)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_READY, NOTIFICATION_VISIBILITY_CHANGED:
			_push_shade()   # on the farm (or shown, or hidden) before its first pose
		NOTIFICATION_EXIT_TREE:
			if _shades != null and is_instance_valid(_shades):
				_shades.give_back(_shade_slot)
				if _sun_slot >= 0:
					_shades.give_back(_sun_slot)
			_shades = null
			_shade_slot = -1
			_sun_slot = -1


func _px(v: float) -> float:
	return v * PX


## How far it reaches from its feet (radius) and how tall it stands: its box for taps.
## How far along the ray `from`+`dir` this animal is met, or INF: its own box, turned the way it faces, so a tap
## lands on the animal under the finger, not on a big neighbour's square.
func hit(from: Vector3, dir: Vector3) -> float:
	var t := global_transform if is_inside_tree() else transform
	var inv := t.affine_inverse()
	var met: Variant = pick_box().intersects_ray(inv * from, inv.basis * dir)
	return from.distance_to(t * (met as Vector3)) if met != null else INF


## The box a tap is tested against, in the animal's own space (facing +X): its body, a little more, and never
## smaller than a fingertip.
func pick_box() -> AABB:
	var half: Vector3
	var mid := 0.0
	if _file_mesh != null:
		var b := AnimalBones.box_of(_file_mesh)
		half = b.size * 0.5 * _size
		mid = b.get_center().x * _size
	else:
		var r := reach()
		half = Vector3(r.x, r.y * 0.5, _r.z * 1.3)
	half = Vector3(maxf(half.x + PICK_PAD, PICK_MIN), half.y + PICK_PAD, maxf(half.z + PICK_PAD, PICK_MIN))
	return AABB(Vector3(mid - half.x, 0.0, -half.z), Vector3(half.x * 2.0, half.y * 2.0, half.z * 2.0))


func reach() -> Vector2:
	var r := maxf(_r.x, _r.z) * 1.6
	return Vector2(maxf(r, 0.12), _leg + _r.y * 2.6 + 0.05)


## Its catalog id (or a young one's for show, HomeEvents).
func item_id() -> String:
	return _id


## Dropped onto the farm (just bought): falls in and lands with a little hop.
func land() -> void:
	drop = Objects3D.DROP_HEIGHT
	var tw := create_tween()
	tw.tween_property(self, "drop", 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if behaviour != null:
		tw.tween_callback(behaviour.poke)


# ---------------------------------------------------------------- moving


## How long it is on the farm, nose to tail, in tiles.
func length() -> float:
	return ground().x


## ..and how wide with it: the ground it takes.
func ground() -> Vector2:
	var file := file_ground(_id)
	return file * _size if file.x > 0.0 else Vector2(reach().x, _r.z * 2.0)


## How deep it lies when it swims: the water at WATERLINE of its back's height, whatever neck it has (23 Dec: by its
## whole height a swan lay under the water with only its neck out).
func _draught() -> float:
	var back := _back_of(_id) * _size
	return maxf(back * WATERLINE - WaterMirror.PLANE, 0.0) if back > 0.0 else reach().y * FLOAT_SINK


## How high the back of a file's animal is (0: it has no file): the highest place where it is still BROAD of its
## widest, which a neck and a head are not. Measured once a kind.
static func _back_of(id: String) -> float:
	if _backs.has(id):
		return _backs[id]
	var back := 0.0
	var model := AssetRegistry.instance(id) if AssetRegistry.has_model(id) else null
	var mi := _first_mesh(model) if model != null else null
	if mi != null:
		var xf := ModelKit.relative(model, mi)
		var box := xf * mi.mesh.get_aabb()
		var wide := PackedFloat32Array()
		wide.resize(BACK_STEPS + 1)
		for k in mi.mesh.get_surface_count():
			for v in xf * (mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				var at := clampi(int((v.y - box.position.y) / box.size.y * BACK_STEPS), 0, BACK_STEPS)
				wide[at] = maxf(wide[at], absf(v.z - box.get_center().z))
		var most := 0.0
		for w in wide:
			most = maxf(most, w)
		for k in wide.size():
			if wide[k] >= most * BROAD:
				back = box.size.y * (k + 1) / BACK_STEPS
	if model != null:
		model.free()
	_backs[id] = back
	return back


## Poses the animal for this frame from its behaviour (call every frame it's on screen).
func update(delta: float) -> void:
	_move(delta)
	_pose(delta)


## The same for one that is watched as it walks (a show's): it moves every frame, and is posed POSE_STEP apart.
func go(delta: float) -> void:
	_move(delta)
	if _pose_due(delta):
		_pose(_since)
	else:
		_settle_contact(behaviour.pose)


## Whether one posed POSE_STEP apart is to be posed now, `delta` seconds on (`_since`: how long after the last time).
func _pose_due(delta: float) -> bool:
	_pending += delta
	if _pending < POSE_STEP * min_stride and delta > 0.0:
		return false
	_since = _pending
	_pending = 0.0
	return true


## To where its mind has it, its body coming round to its way.
func _move(delta: float) -> void:
	# On water it sits low, its legs under the surface; its peck is a dabble, tipping forward with its head under.
	float_share = move_toward(float_share, 1.0 if afloat else 0.0, FLOAT_EASE * delta)
	var mirrored := afloat and not small and in_water and float_share > 0.5
	if mirrored != _mirrored and _file_mesh != null:
		_mirrored = mirrored
		_file_mesh.material_overlay = DecorMotion.swimmer() if mirrored else null
	if behaviour != null:
		behaviour.can_rest = _lies and not afloat
		behaviour.on_water = afloat
		# (a young one rides high on the water, like a cork: its head is most of its height; owner, 17 Dec)
		var sunk := _draught() * (YOUNG_FLOAT if rig.young else 1.0) * float_share if float_share > 0.0 else 0.0
		var at := home + IsoProjection.ground_of(behaviour.offset) + Vector3(0, drop + perch - sunk, 0)
		if at != position:
			position = at
	# (only while it feeds: a swimmer asleep keeps its head low without going under)
	var feeding := behaviour != null and behaviour.state == AnimalBehaviour.State.GRAZE
	dabble = move_toward(dabble, 1.0 if feeding else 0.0, DABBLE_EASE * delta)
	# Face where it's going: it comes round to its way, stepping round as it turns (its mind waits for it
	# to, before it sets off, and moves its legs for the turn: AnimalBehaviour.turned).
	var moved := position - _last
	_last = position
	var was := heading
	var left := 0.0   # (how far round it still has to come)
	var off := 0.0
	var way := IsoProjection.ground_of(behaviour.going) if behaviour != null else Vector3.ZERO
	if way.length() > 0.0:
		var want := atan2(-way.z, way.x)
		left = _come_round(want, TURN_RATE, delta)
		off = absf(left)
	elif behaviour == null or not behaviour.keep_facing:
		# Standing (grazing, idling): it settles side-on to the view, as FarmVille always showed its animals,
		# never tail-on or head-on (which, from above, reads as a pole).
		var rest := REST_RIGHT if absf(angle_difference(heading, REST_RIGHT)) < absf(angle_difference(heading, REST_LEFT)) \
			else REST_LEFT
		if behaviour != null and is_finite(behaviour.face):
			rest = behaviour.face
		left = _come_round(rest, SETTLE_RATE, delta)
	if behaviour != null:
		behaviour.turned(off, absf(angle_difference(was, heading)) * _r.x * 2.0 * SHUFFLE_REACH)
	var faces := Vector3(0.0, heading, -DABBLE_TIP * dabble * float_share)
	if faces != _faces:
		_faces = faces
		rotation = faces
	_speed = Vector2(moved.x, moved.z).length() / maxf(delta, 0.0001) / _walk_speed if delta > 0.0 else 0.0
	_turning = left


## Its body as its mind holds it, `delta` seconds after it was last posed.
func _pose(delta: float) -> void:
	var p: AnimalPose = behaviour.pose if behaviour != null else AnimalPose.rest()
	# The body's weight: how fast it's going (in walks), turning, hopping, and whether it's been tapped and
	# should look round at you.
	var keen := clampf(behaviour.noticed / 0.4, 0.0, 1.0) if behaviour != null else 0.0
	motion.step(delta, _speed, heading, p.hop, _turning, _yaw_to_camera() if keen > 0.0 else 0.0, keen)
	if behaviour != null and behaviour.calling:
		behaviour.calling = false
		_call()
	_since = delta
	if _file_mesh != null:
		_pose_file(p)
	else:
		_pose_stand_in(p)
	_settle_contact(p)


## Stands it where something else carries it (StageActor: it leaps, slides, swims): at `at`, facing `yaw`, `over`
## what is under it (`shaded`: with its shade there), its image in the water while it is `wet`; its pose is its mind's.
## It moves each frame, and is posed POSE_STEP apart.
func carry(delta: float, at: Transform3D, yaw: float, over: float, wet: bool, shaded: bool) -> void:
	var size := scale
	transform = at
	scale = size
	heading = yaw
	_faces = Vector3.INF
	_last = position
	drop = over
	if wet != _mirrored and _file_mesh != null:
		_mirrored = wet
		_file_mesh.material_overlay = DecorMotion.swimmer() if wet and not small else null
	if _pose_due(delta):
		motion.step(_since, 0.0, yaw, 0.0, 0.0)
		if _file_mesh != null:
			_pose_file(behaviour.pose)
		else:
			_pose_stand_in(behaviour.pose)
	_contact.visible = shaded
	_settle_contact(behaviour.pose)


## Whether its soft shade lies under it (none on the water).
func shade(shown: bool) -> void:
	_contact.visible = shown


## A ready animal calls (AnimalBehaviour.calling; posed only on screen, so only one in view is heard).
func _call() -> void:
	call_out(_id)


## One of the farm's animals calls by itself: the farm at most once each AnimalRig.life `call_gap` seconds, so a farm
## of ready animals (and of homes, HomeCalls) is a call now and then, not a din. Whether it did.
static func call_out(id: String, gain_db := 0.0) -> bool:
	var now := Time.get_ticks_msec()
	if now < _calls_quiet_until:
		return false
	_calls_quiet_until = now + roundi(AnimalRig.life("call_gap", 30.0) * 1000.0)
	var its := AnimalRig.of(Game.item_data(id))
	Sound.voice(its.family, its.young, id, gain_db)
	return true


## Which way to turn the head to look at the camera, from straight ahead (radians, + to its left).
func _yaw_to_camera() -> float:
	if not is_inside_tree():
		return 0.0
	var local := global_transform.basis.inverse() * -IsoProjection.forward()
	return atan2(-local.z, local.x)


## The contact shade stays on the ground and fades as the animal leaves it (a hop, dropping in, a bee).
func _settle_contact(p: AnimalPose) -> void:
	var air := drop + p.hop * _leg * 0.55 + p.lift * _leg / LEG_SHARE
	if rig.type == "bug":
		air += _body.position.y  # a bee hovers: only a faint patch under it
	if _contact.position.y != CONTACT_LIFT - drop:
		_contact.position.y = CONTACT_LIFT - drop
	var fade := clampf(air / maxf(_r.y * 3.0, 0.05), 0.0, 0.85)
	if _contact_strength != 1.0 - fade:
		_contact_strength = 1.0 - fade
		_contact.scale = Vector3.ONE * (1.0 - fade * 0.3)
	_push_shade()


## The stand-in's pose: its body rides on its legs' height, rising with each step and a hop, leaning and swaying
## with its weight (AnimalMotion), as the animal it stands in for does.
func _pose_stand_in(p: AnimalPose) -> void:
	var rise := pow(sin(p.gait * TAU * 2.0), 2.0) * _leg * 0.06 * p.stride
	_body.position = Vector3(0, _leg + _r.y * 0.62 + rise + p.hop * _leg * 0.55, 0)
	var sway := sin(p.gait * TAU) * STAND_IN_SWAY * p.stride   # (a file's walk sways by itself)
	_body.rotation = Vector3(motion.roll + sway, 0, motion.pitch)


## The knee (or hock) of a two-bone leg from hip to foot, bending forward for forelegs, back for hind.
func _knee(hip: Vector3, foot: Vector3, fore: bool) -> Vector3:
	var bone := absf(foot.y - hip.y) * 0.56
	var j := AnimalGait.joint(Vector2(hip.x, -hip.y), Vector2(foot.x, -foot.y), bone, bone, -1.0 if fore else 1.0)
	return Vector3(j.x, -j.y, hip.z)


