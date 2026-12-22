class_name FarmLife
extends Node
## The minds of the farm's animals: one AnimalBehaviour per animal (and stray) on the farm, kept in step
## with Game.objects and updated every frame, whether or not anything draws them. The 3D animals (and the
## 2D ones, where the 2D world is used) only read from here, so there's one place where an animal decides
## what to do, and drawing it never changes that.

const THINK_EVERY := 2   # each mind thinks every this many frames (staggered), with the time that passed
const WANDER := 0.22   # how far an animal strays from its tile centre, in tiles
const MOTHER_NEAR := 2.5   # tiles a young one at large looks for its mother within (_find_mothers)
const READY_EVERY := 2.0   # seconds between asking which animals at large are ready (tell_ready)

var _minds := {}       # uid -> {"mind": AnimalBehaviour, "key": String}
var _queued := false
var _whole := true     # the look queued is at every animal, not only at `_due`
var _due := {}         # uid -> true: what a change said came, went or moved (Game.changed_uids)
var _farmer_in := 0.0   # seconds until it next looks whether the farmer is walking by
var _ready_in := 0.0    # seconds until it next asks which animals are ready (tell_ready)


func _ready() -> void:
	Game.objects_changed.connect(queue_sync)
	Game.object_changed.connect(sync_one)
	sync()


static func lives(o: Dictionary) -> bool:
	return o.get("stray", false) or Game.kind_of(o) == "animal"


func queue_sync() -> void:
	if Game.changed_uids.is_empty():
		_whole = true
	for uid: int in Game.changed_uids:
		_due[uid] = true
	if not _queued:
		_queued = true
		sync.call_deferred()


## A new animal, or one moved to a new spot or turned into another (a calf grown up), starts afresh there,
## on its own beat (seeded by its uid, so the farm moves the same way each time it loads).
func sync() -> void:
	var pt := PerfReadout.start()
	sync_timed()
	PerfReadout.stop("animals_sync", pt)


func sync_timed() -> void:
	_queued = false
	var due := _due
	_due = {}
	if not _whole:
		_sync_due(due)
		return
	_whole = false
	var seen := {}
	for o in Game.objects:
		if not lives(o):
			continue
		var uid := int(o["uid"])
		seen[uid] = true
		_mind_kept(uid, o)
	for uid in _minds.keys():
		if not seen.has(uid):
			_minds.erase(uid)
	_find_mothers()


## Only what a change said it touched (a full farm has hundreds of minds, and one cow placed looked at them all).
func _sync_due(uids: Dictionary) -> void:
	var moved := false
	for uid: int in uids:
		var o := Game.object_by_uid(uid)
		if o.is_empty() or not lives(o):
			moved = _minds.erase(uid) or moved
		else:
			moved = _mind_kept(uid, o) or moved
	if moved:
		_find_mothers()


## Gives `o` a mind of its own there unless it has it already. Whether it is a new one.
func _mind_kept(uid: int, o: Dictionary) -> bool:
	var key := "%s|%d|%d" % [o["id"], int(o["row"]), int(o["col"])]
	if str(_minds.get(uid, {}).get("key", "")) == key:
		return false
	_minds[uid] = {"key": key, "home": _home(o), "mind": AnimalBehaviour.new(AnimalRig.of(Game.item_data(o["id"])),
		uid * 7919, Vector2(WANDER * FarmGrid.TILE_W / 2.0, WANDER * FarmGrid.TILE_H / 2.0))}
	return true


## One thing changed where it stands (a calf grown up into a cow): its mind only.
func sync_one(uid: int) -> void:
	var o := Game.object_by_uid(uid)
	if o.is_empty() or not lives(o):
		return
	if _mind_kept(uid, o):
		_find_mothers()   # (a calf grown up is a mother now, and no longer anyone's young)


## Each young one at large has the nearest grown one of its family within MOTHER_NEAR tiles as its mother (owner,
## 5 Dec): it keeps to her side (AnimalBehaviour.mother). Asked when the farm's animals change.
func _find_mothers() -> void:
	var children: Array[Dictionary] = []
	var grown := {}   # family -> the grown ones' minds (each young one is measured against its own family only)
	for m: Dictionary in _minds.values():
		var mind := m["mind"] as AnimalBehaviour
		mind.mother = null
		if mind.rig.young:
			children.append(m)
		else:
			(grown.get_or_add(mind.rig.family, []) as Array).append(m)
	for m in children:
		var young := m["mind"] as AnimalBehaviour
		var home: Vector2 = m["home"]
		var best := MOTHER_NEAR
		for other: Dictionary in grown.get(young.rig.family, []):
			var step := (other["home"] as Vector2) - home
			if step.length() <= best:
				best = step.length()
				young.mother = other["mind"]
				young.mother_from = IsoProjection.grid_of(Vector3(step.x, 0.0, step.y))


## A tapped animal's neighbours within AnimalRig.life `glance_reach` tiles turn to it a moment (owner, 5 Dec).
## Returns how many did.
func glance_from(uid: int) -> int:
	var at: Dictionary = _minds.get(uid, {})
	if at.is_empty():
		return 0
	var reach := AnimalRig.life("glance_reach", 1.6)
	var n := 0
	for other: int in _minds:
		var d: Vector2 = (at["home"] as Vector2) - (_minds[other]["home"] as Vector2)
		if other != uid and d.length() <= reach \
				and (_minds[other]["mind"] as AnimalBehaviour).notice(signf(d.x - d.y), AnimalRig.life("glance_look", 1.0)):
			n += 1   # (screen right is +col, -row)
	return n


## Which animals at large are ready to collect (AnimalBehaviour.ready: they call now and then), asked every
## READY_EVERY seconds: readiness comes with time passing, not with a change to the farm. Returns how many are.
func tell_ready() -> int:
	var n := 0
	for uid: int in _minds:
		var o := Game.object_by_uid(uid)
		var due: bool = not o.is_empty() and not o.get("stray", false) and Game.is_ready(o)
		(_minds[uid]["mind"] as AnimalBehaviour).ready = due
		n += int(due)
	return n


func mind(uid: int) -> AnimalBehaviour:
	var m: Dictionary = _minds.get(uid, {})
	return m.get("mind")


## Where an animal's home spot is, in tiles (x: col, y: row), as the farmer's position is.
static func _home(o: Dictionary) -> Vector2:
	return Vector2(float(o["col"]) + 0.5, float(o["row"]) + 0.5)


## The farmer walking by: animals near their way turn to watch them a moment (AnimalRig.farmer; looks only).
## Returns how many turned (tests).
func see_farmer(at: Vector2) -> int:
	var reach := AnimalRig.farmer("reach", 2.2)
	var turned := 0
	for m in _minds.values():
		var d: Vector2 = at - (m["home"] as Vector2)
		if d.length() <= reach and (m["mind"] as AnimalBehaviour).see_farmer(signf(d.x - d.y)):
			turned += 1   # (screen right is +col, -row)
	return turned


func _process(delta: float) -> void:
	var pt := PerfReadout.start()
	_process_timed(delta)
	PerfReadout.stop("animals_think", pt)


func _process_timed(delta: float) -> void:
	_ready_in -= delta
	if _ready_in <= 0.0:
		_ready_in = READY_EVERY
		tell_ready()
	_farmer_in -= delta
	if _farmer_in <= 0.0:
		_farmer_in = AnimalRig.farmer("every", 1.5)
		if Game.player.is_walking():
			see_farmer(Game.player.pos)
	var frame := Engine.get_process_frames()
	var n := 0
	for m in _minds.values():
		var due: float = float(m.get("owed", 0.0)) + delta
		if (frame + n) % THINK_EVERY == 0:
			(m["mind"] as AnimalBehaviour).update(due)
			due = 0.0
		m["owed"] = due
		n += 1
