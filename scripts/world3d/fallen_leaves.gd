class_name FallenLeaves
extends Node3D
## Autumn's leaves once down (the owner approved the look and the motion from a film, 27 Dec 2026): thick at the foot
## of each tree, from when it has turned, and thin away from it, a few blown downwind, none on plots or under anything
## else; and on every water near such trees, drifting, most by the bank the wind blows to. Two batches, one lying, one
## floating, and all their moving is the shader's (shaders/leaf3d.gdshader): a gust makes them hop as it passes,
## someone walking through stirs them up, wet ones stick. They build up and go with the season (`Autumn.carpet`). Laid
## out again only when the farm changes in autumn; outside it there is nothing. Numbers: data/autumn.json; how many:
## Quality `fallen_leaves`.

const JUMPS := 0.5             # tiles: nobody goes so far in a frame, so this is another, newly come
const LOOK_EVERY := 0.5        # seconds between looks at the farm and the season
const QUIET := 0.7             # ..once it has been left alone so long, in seconds, or so long after it first changed
const WAITS := 2.0
const WORK_USEC := 1500        # laying them out is spread over frames: this much of each
const PASSERS := 4             # how many going by stir the leaves at once (leaf3d `passing`)
const STIRS := 1.0             # tiles a second someone must go for the leaves to fly up in full
const SETTLES := 2.5           # how quickly they settle after (per second)
const SURFACE := 0.008         # a leaf floats this far over the water
const WITHIN := 0.72           # how far out from a water's middle they float, of its reach (its shore wanders)
const LAST_COMES := 0.9        # a tree's last leaves lie once autumn is shown this far
const FLOATS := 20             # numbers a card of a batch is told by: where it is, its colour, its own

var life: TreeLife             # which trees have turned, and who goes by (Farm3D)
var clock := 0.0
var spots := PackedVector3Array()   # where they lie

var _lying: MultiMeshInstance3D
var _floating: MultiMeshInstance3D
var _laid_for := 0             # the farm it was laid out for (`_fingerprint`; 0: not laid out)
var _changed := true
var _plowed := false           # a tile leaves lie on was plowed
var _stood := {}               # each thing the leaves were laid by, as `_place_of` had it
var _tiles := {}               # the tiles leaves lie on: index -> true
var _todo: Array = []          # what still has to have its leaves laid: [thing, how many leaves]
var _cards := PackedFloat32Array()   # the cards laid so far
var _wait := 0.0
var _since := 0.0              # seconds since the farm last changed, and since the first change not yet laid out
var _waited := 0.0
var _there := 0.0              # how much of the carpet shows, on its way to the season's (_gather)
var _opened := false           # it has shown a farm: from here on leaves come and go one by one
var _held := ""                # the season held by hand when this last looked (Season.held)
var _was: Array[Vector2] = []  # where those going by were last frame
var _by := PackedVector2Array()     # where each of them last was, for the leaves still settling
var _stir := PackedFloat32Array()   # ..and how hard each stirs them now
var _told_some := false
var _stood_seen := 0           # ..and TreeLife's count of looks at the trees by its homes
var _waters_seen := 0          # the farm's waters when last looked at (they come as their things go up)


func _ready() -> void:
	_stir.resize(PASSERS)
	_by.resize(PASSERS)
	Quality.notifier.emitted.connect(_lay_again)


## The graphics level changed: another number of leaves.
func _lay_again() -> void:
	_changed = true


## The farm changed: looked at again soon, if what changed can move a leaf. A tree harvested or a building collected
## from stands where it stood, so nothing is asked of the rest of the farm (the review of autumn, 27 Dec).
func queue_rebuild() -> void:
	if _changed or (Autumn.carpet(Game.now()) <= 0.0 and _there <= 0.0):
		_changed = true
		return
	if Game.changed_uids.is_empty():   # (it does not say what: anything may have)
		_changed = true
		return
	for uid: int in Game.changed_uids:
		if _place_of(uid) != _stood.get(uid, 0):
			_since = 0.0
			_changed = true
			return


## What the leaves have to do with thing `uid`, as one number: what it is and where it stands (0: nothing).
func _place_of(uid: int) -> int:
	var o := Game.object_by_uid(uid)
	return 0 if o.is_empty() or not o.has("row") or Game.kind_of(o) == "animal" else hash([o["id"], o["row"], o["col"]])


## Plot `i` changed (-1: the field): looked at again only if leaves lie there.
func plot_changed(i: int) -> void:
	if i < 0 or _tiles.has(i):
		_since = 0.0
		_changed = true
		_plowed = true


func _process(delta: float) -> void:
	_gather(delta)
	_wait -= delta
	_since += delta
	_waited = _waited + delta if _changed else 0.0
	# (a field being plowed: laid out once it is done, or after WAITS, not again at every furrow)
	if _wait <= 0.0 and (not _changed or _lying == null or _since > QUIET or _waited > WAITS):
		_wait = LOOK_EVERY
		look()
	if not _todo.is_empty():
		_work(WORK_USEC)
	if _lying == null:
		return
	clock += delta
	for part: MultiMeshInstance3D in [_lying, _floating]:
		(part.material_override as ShaderMaterial).set_shader_parameter("clock", clock)
	_stirred(delta)


## The leaves that lie come and go one by one, however suddenly the season says how many (a season picked by hand); a
## farm just opened has them all.
func _gather(delta: float) -> void:
	var to := Autumn.carpet(Game.now())
	if _held != Season.held and not Game.look_turn.on():
		_opened = false
	_held = Season.held
	var was := _there
	_there = SurfaceWeather.ease_toward(_there, to, delta, 1.0 / float(WeatherEvents.rule("gather", "leaves")),
		1.0 / float(WeatherEvents.rule("gather", "leaves_go"))) if _opened else to
	_opened = true
	if _there != was:
		_wait = 0.0 if was <= 0.0 or _there <= 0.0 else _wait
		_tell()


func _tell() -> void:
	if _lying == null:
		return
	for part: MultiMeshInstance3D in [_lying, _floating]:
		(part.material_override as ShaderMaterial).set_shader_parameter("there", _there)


## Has the leaves laid out again if the farm has changed (`_work`, over the next frames), and clears them away outside
## autumn.
func look() -> void:
	if not _opened:
		_gather(0.0)
	if _there <= 0.0 or life == null:
		_todo.clear()
		_laid_for = 0
		if _lying != null:
			_clear()
		return
	life.turned()   # (the trees at homes looked at again, if any has come up since)
	if _changed or _laid_for == 0 or life.stood != _stood_seen \
			or (life.objects != null and hash(life.objects.waters()) != _waters_seen):
		_changed = false
		if _fingerprint() != _laid_for or _plowed:
			_begin()
	_tell()


func _clear() -> void:
	_lying.queue_free()
	_floating.queue_free()
	_lying = null
	_floating = null


## What the leaves lie by, as one number: each thing and where it stands, the waters and the level.
func _fingerprint() -> int:
	_waters_seen = hash(life.objects.waters()) if life.objects != null else 0
	_stood_seen = life.stood
	var parts: Array = [Game.farm_size, Quality.value("fallen_leaves"), _waters_seen,
		hash(life.shedding().map(func(o: Dictionary) -> String: return str(o["id"])))]
	_stood.clear()
	for o: Dictionary in Game.objects:
		var place := _place_of(int(o["uid"]))
		if place != 0:
			_stood[int(o["uid"])] = place
			parts.append(place)
	return hash(parts)


## Lists what is to have leaves, and how many each: every tree by how far its crown reaches.
func _begin() -> void:
	_laid_for = _fingerprint()
	_plowed = false
	_tiles.clear()
	_todo.clear()
	_cards.clear()
	spots.clear()
	var a_tile := float(Autumn.rule("carpet", "a_tile")) * float(Autumn.rule("carpet", "reach"))
	var wanted := 0.0
	for o: Dictionary in life.shedding():
		# (one that keeps its leaves drops some all the same, in its own green)
		var turns := Autumn.hue_of(TreeLife.item_of(o)) > 0
		_todo.append([o, life.top_of(o) * a_tile * (1.0 if turns else float(Autumn.rule("carpet", "stays")))])
		wanted += _todo[-1][1]
	var share := minf(1.0, float(Quality.value("fallen_leaves")) / maxf(wanted, 1.0))
	for row: Array in _todo:
		row[1] = int(row[1] * share)
	_todo.append([])   # (the last of the work: the waters', and showing them)


## Lays leaves for `usec` microseconds, thing by thing; the last of them done, they take the old ones' place.
func _work(usec: int) -> void:
	var until := Time.get_ticks_usec() + usec
	while not _todo.is_empty() and Time.get_ticks_usec() < until:
		var row: Array = _todo.pop_front()
		if row.is_empty():
			_show()
			return
		# (its own luck: a tree's leaves stay where they lie when something else on the farm changes)
		var luck := RandomNumberGenerator.new()
		luck.seed = hash(row[0]["crown"]) if row[0].has("crown") else int(row[0].get("uid", 0))
		_under(row[0], life.top_of(row[0]) * float(Autumn.rule("carpet", "reach")), row[1], luck)


## All of the work at once (a test).
func finish() -> void:
	while not _todo.is_empty():
		_work(1000000)


func _show() -> void:
	if _lying != null:
		_clear()
	_lying = _batch(_cards, 1)
	_cards = PackedFloat32Array()
	_float()
	_floating = _batch(_cards, 2)
	_cards = PackedFloat32Array()
	_tell()


## One draw of `cards`, `does` as leaf3d has it.
func _batch(cards: PackedFloat32Array, does: int) -> MultiMeshInstance3D:
	var mm := FallingLeaves.cards(cards.size() / FLOATS)
	if not cards.is_empty():
		mm.buffer = cards
	var part := MultiMeshInstance3D.new()
	part.multimesh = mm
	part.material_override = FallingLeaves.material(does)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


## A leaf off tree `o` at `at`, as wide as `size` says and tipped up to `tilt`, added to the cards. It comes once its
## tree has turned (`from`: how far autumn is shown by then, each leaf a little later than the last).
func _lay(at: Vector3, o: Dictionary, size: Array, tilt: float, luck: RandomNumberGenerator) -> void:
	var it := TreeLife.item_of(o)
	var hue := Autumn.hue_of(it)
	var across := luck.randf_range(float(size[0]), float(size[1])) * TreeLife.leaf_share(o)
	var col := Autumn.fallen(hue, luck) if hue > 0 else life.leaf_colour(o, luck) * FallingLeaves.painted()
	var own := luck.randf()
	var from := lerpf(Autumn.lies_from(hue, life.crown_of(o)), LAST_COMES, own) if hue > 0 else 0.0
	_cards.append_array(PackedFloat32Array([across, 0, 0, at.x, 0, 1, 0, at.y, 0, 0, 1, at.z,
		col.r, col.g, col.b, own, luck.randf() * TAU, Autumn.shape_of(it), luck.randf_range(-tilt, tilt), from]))


## `count` leaves round the foot of tree `o`, whose crown reaches `reach` tiles, as far as the ground there is open. A
## tree in an orchard or by a home is laid under as one standing alone is (owner, 30 Dec: "one system only").
func _under(o: Dictionary, reach: float, count: int, luck: RandomNumberGenerator) -> void:
	var foot := life.crown_of(o)
	var size: Array = Autumn.rule("carpet", "size")
	var tilt := float(Autumn.rule("carpet", "tilt"))
	for k in count:
		var way := Vector2.from_angle(luck.randf() * TAU)
		var out_by := absf(luck.randfn(0.0, float(Autumn.rule("carpet", "spread"))))
		var at := Vector2(foot.x, foot.z) + way * (0.1 + reach * out_by)
		if luck.randf() < float(Autumn.rule("carpet", "trail")):
			var far := luck.randf_range(0.3, float(Autumn.rule("carpet", "trail_far")))
			at += Vector2(TreeLife.BLOWS.x, TreeLife.BLOWS.z) * far
		var ground := _ground(at, luck)
		if ground >= 0.0:
			_tiles[Game.index_of(floori(at.y), floori(at.x))] = true
			spots.append(Vector3(at.x, 0, at.y))
			_lay(Vector3(at.x, ground + luck.randf_range(FallingLeaves.LAND.x, FallingLeaves.LAND.y), at.y), o,
				size, tilt, luck)


## Whether `at` is open grass: on the farm, nothing on it, not a plot.
static func open_grass(at: Vector2) -> bool:
	var row := floori(at.y)
	var col := floori(at.x)
	if row < 0 or col < 0 or row >= Game.farm_size or col >= Game.farm_size:
		return false
	var i := Game.index_of(row, col)
	return Game.field.phase(i) == Game.Phase.GRASS and Game.object_at(i).is_empty()


## How high the ground is that a leaf may lie on at `at`: the farm's grass, a path now and then, a building's open yard;
## under 0 where none may (a plot, whatever stands there, water).
func _ground(at: Vector2, luck: RandomNumberGenerator) -> float:
	var row := floori(at.y)
	var col := floori(at.x)
	if row < 0 or col < 0 or row >= Game.farm_size or col >= Game.farm_size:
		return -1.0
	var i := Game.index_of(row, col)
	if Game.field.phase(i) != Game.Phase.GRASS:
		return -1.0
	var there := Game.object_at(i)
	if there.is_empty() or Game.kind_of(there) == "tree" or Autumn.sheds(Game.item_data(str(there["id"]))):
		return 0.0
	if Game.links.group_of(str(there["id"])) == "path":
		return 0.0 if luck.randf() < float(Autumn.rule("carpet", "on_path")) else -1.0
	return life.objects.yard_at(int(there["uid"]), at) if life.objects != null else -1.0


## The leaves on every water near trees, theirs.
func _float() -> void:
	var all := life.shedding()
	if life.objects == null:
		return
	var luck := RandomNumberGenerator.new()
	for water: Array in life.objects.waters():
		var middle: Vector3 = water[0]
		var reach: Vector2 = water[1]
		var by := all.filter(func(o: Dictionary) -> bool:
			var crown := life.crown_of(o)
			return Vector2(middle.x, middle.z).distance_to(Vector2(crown.x, crown.z)) \
				< float(Autumn.rule("floating", "near")))
		if by.is_empty():
			continue
		luck.seed = hash(middle)
		var count := int(Autumn.rule("floating", "basin"))
		if water[2]:
			count = clampi(roundi(reach.x * reach.y * PI * float(Autumn.rule("floating", "a_tile"))), 2,
				int(Autumn.rule("floating", "most")))
		for k in count:
			var a := luck.randf() * TAU
			var d := sqrt(luck.randf()) * WITHIN
			if luck.randf() < float(Autumn.rule("floating", "to_bank")):
				a = atan2(TreeLife.BLOWS.z, TreeLife.BLOWS.x) + luck.randf_range(-0.9, 0.9)
				d = luck.randf_range(0.8, 1.0) * WITHIN
			_lay(middle + Vector3(cos(a) * d * reach.x, SURFACE, sin(a) * d * reach.y), by[luck.randi() % by.size()],
				Autumn.rule("floating", "size"), 0.0, luck)


## Tells the lying leaves who goes through them, and how fast: they fly up to each side and settle after. One going by
## is the one that was nearest to where it is a frame ago (the list is made anew each frame, and shifts as one stops).
func _stirred(delta: float) -> void:
	var going: Array[Vector2] = []
	if life.passers.is_valid():
		going = life.passers.call()
	if going.is_empty() and not _told_some:
		_was.clear()
		return
	var told: Array[Vector4] = []
	var stirs := false
	for k in PASSERS:
		var fast := 0.0
		if k < going.size() and not _was.is_empty():
			var near := INF
			for was in _was:
				near = minf(near, going[k].distance_to(was))
			fast = clampf(near / maxf(delta, 0.001) / STIRS, 0.0, 1.0) if near < JUMPS else 0.0
		_stir[k] = maxf(fast, _stir[k] - SETTLES * delta)
		stirs = stirs or _stir[k] > 0.0
		if k < going.size():
			_by[k] = going[k]
		told.append(Vector4(_by[k].x, _by[k].y, _stir[k], 0.0))
	_was = going
	if stirs or _told_some:
		(_lying.material_override as ShaderMaterial).set_shader_parameter("passing", told)
	_told_some = stirs
