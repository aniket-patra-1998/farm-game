class_name ObjectLayer
extends Node2D
## Everything standing on the farm, one FarmPiece node each, drawn in correct depth order.
##
## Depth: on an isometric grid a 1x1 tile (r, c) is drawn by its diagonal r + c. A footprint of w x h
## tiles starting at (r, c) must come after every tile that overlaps it on screen from behind and before
## every tile in front; for footprints whose sides differ by at most one tile that is exactly "after the
## diagonal r + c + min(w, h) - 1". So plots get z = 2 * (r + c) and objects 2 * (r + c + min(w, h) - 1) + 1,
## which keeps tiles and objects correctly interleaved without any per-frame sorting.

const Z_BASE := -2000   # pieces sit below the overlay and effects (z >= 0) and above the ground

const CULL_MARGIN := 120.0  # px around the screen within which animals keep redrawing
const FULL_RATE_ZOOM := 0.55  # zoomed out further than this, animals redraw every other frame
const IDLE_REDRAW := 1.0 / 20.0  # seconds between redraws of an animal standing still
const MIN_TURN_WIDTH := 0.06  # an animal mid-turn is never drawn at zero width


var grid: FarmGrid
var pieces := {}        # "p<index>" or "o<uid>" -> FarmPiece
var wind := 0.6           # from the weather: how hard plants and trees sway
var three_d := false      # the farm is drawn in 3D: pieces with a 3D model are hidden (Objects3D draws them)

var _sync_queued := false
var _due := {}          # the things a change named since the last sync (in 3D only they are looked at)..
var _all_due := true    # ..or everything is
var _settled := false   # after the first sync, new pieces arrive with an animation (not on loading)

var _ready_list: Array = []  # pieces showing something ready, kept fresh by refresh_all and sync


var _clock := 0.0
var _frame := 0


func _ready() -> void:
	SlowLook.every(self, 1.0, refresh_all)   # crops change stage and things become ready over time


static func plot_z(row: int, col: int) -> int:
	return Z_BASE + 2 * (row + col)


static func object_z(row: int, col: int, fp: Vector2i) -> int:
	return Z_BASE + 2 * (row + col + mini(fp.x, fp.y) - 1) + 1


## Coalesces many change signals in one frame into a single sync, of what the changes name when they name it.
func queue_sync() -> void:
	_all_due = _all_due or Game.changed_uids.is_empty()
	for uid: int in Game.changed_uids:
		_due[uid] = true
	if not _sync_queued:
		_sync_queued = true
		_sync_told.call_deferred()


func _sync_told() -> void:
	if _all_due or not three_d or not _settled:
		sync()
		return
	_sync_queued = false
	for uid: int in _due:
		var key := "o%d" % uid
		if Game.object_by_uid(uid).is_empty() or uid == int(grid.placing.get("uid", -1)):
			_drop(key)
		else:
			_show(key)
	_due.clear()


## A single plot changed: add, drop or redraw just its piece.
func on_plot(i: int) -> void:
	if i < 0:
		queue_sync()
		return
	_sync_plot(i)


func sync() -> void:
	_sync_queued = false
	_all_due = false
	_due.clear()
	var want := {}
	var n := Game.farm_size
	if not three_d:   # (in 3D a plot has no piece here: Plots3D and Crops3D are the whole of it)
		for r in n:
			for c in n:
				var i := Game.index_of(r, c)
				if _wants_plot(i):
					want["p%d" % i] = true
	var lifted := int(grid.placing.get("uid", -1))
	for o in Game.objects:
		if int(o["uid"]) != lifted:
			want["o%d" % int(o["uid"])] = true
	for key: String in pieces.keys():
		if not want.has(key):
			_drop(key)
	for key: String in want:
		_show(key)
	_note_ready()
	_settled = true


func _drop(key: String) -> void:
	if pieces.has(key):
		(pieces[key] as FarmPiece).queue_free()
		pieces.erase(key)


## Piece `key` as what it stands for is now, made if it is new.
func _show(key: String) -> void:
	var p: FarmPiece = pieces.get(key)
	if p == null:
		p = FarmPiece.new()
		p.grid = grid
		if key.begins_with("p"):
			p.plot = int(key.substr(1))
		else:
			p.uid = int(key.substr(1))
		p.phase = randf() * TAU
		pieces[key] = p
		add_child(p)
		_place(p)
		p.refresh()
		if p.plot < 0 and three_d and Objects3D.handles(Game.object_by_uid(p.uid)):
			p.visible = false   # (its 3D twin is the whole of it)
		elif _settled:
			if p.plot >= 0:
				p.rise()
			else:
				p.drop_in()
		return
	if three_d and Objects3D.handles(Game.object_by_uid(p.uid)):
		p.visible = false   # its 3D twin is the whole of it: nothing here to place, redraw or land
		return
	var moved_from := p.base
	_place(p)
	p.refresh()
	if _settled and p.plot < 0 and moved_from != p.base:
		p.drop_in()  # moved: it lands in its new spot


## Thing `uid` changed where it stands (Game.object_changed): its piece is drawn again, nothing else looked at.
func refresh_one(uid: int) -> void:
	var p: FarmPiece = pieces.get("o%d" % uid)
	if p == null or (three_d and Objects3D.handles(Game.object_by_uid(uid))):
		return
	p.refresh()
	_note_ready()


## A tapped object squashes and springs back.
func bounce(uid: int) -> void:
	var p: FarmPiece = pieces.get("o%d" % uid)
	if p != null:
		p.bounce()


func refresh_all() -> void:
	wind = {
		"clear": 0.6,
		"partly_cloudy": 0.8,
		"cloudy": 1.0,
		"rain": 1.5,
		"storm": 2.4,
		"fog": 0.35,
		"snow": 0.9,
		"leaf_fall": 1.1
	}.get(Game.weather()["state"], 0.6)
	for p in pieces.values():
		# In 3D the hidden pieces draw nothing (their 3D twins show it); they only report what's ready.
		if not three_d or (p as FarmPiece).visible:
			(p as FarmPiece).refresh()
	_note_ready()


## The pieces with something ready, for the 2D world's ready signs. (In 3D those are ReadyMarks' and nothing reads
## this list: asking every piece each second and after every change was work for nobody.)
func _note_ready() -> void:
	_ready_list = [] if three_d else pieces.values().filter(func(p): return p.is_ready())


## Every piece redrawn (art arrived, day changed...).
func redraw_all() -> void:
	for p in pieces.values():
		(p as FarmPiece).force_redraw()


func _wants_plot(i: int) -> bool:
	return not three_d and Game.field.phase(i) != GameState.Phase.GRASS and not Game.is_occupied(i)


func _sync_plot(i: int) -> void:
	var key := "p%d" % i
	var has := pieces.has(key)
	if _wants_plot(i) != has:
		queue_sync()
	elif has:
		var p := pieces[key] as FarmPiece
		p.refresh()
		if p.is_ready() and not _ready_list.has(p):
			_ready_list.append(p)


func _place(p: FarmPiece) -> void:
	if p.plot >= 0:
		p.z_index = plot_z(GameState.row_of(p.plot), GameState.col_of(p.plot))
		p.base = grid.center_of(p.plot)
		p.visible = not three_d  # in 3D, Plots3D and Crops3D draw the plot
	else:
		var o := Game.object_by_uid(p.uid)
		var fp := Game.footprint(o["id"])
		p.z_index = object_z(int(o["row"]), int(o["col"]), fp)
		var g := grid.corners_of(int(o["row"]), int(o["col"]), fp.x, fp.y)
		var new_base := (g[0] + g[2]) / 2.0
		var moved := new_base != p.base
		p.base = new_base
		p.motion = motion_of(o)
		if moved:
			p.wander_reset()
		# Its mind lives in FarmLife (shared with the 3D world); the piece only draws it.
		p.animal = grid.life.mind(int(o["uid"])) if p.is_animal() else null
		p.flip = -1.0 if GameState.turned_across(o) else 1.0
		p.visible = not (three_d and Objects3D.handles(o))
	p._apply_pose()


## How a thing moves: animals wander and breathe, birds also peck, trees sway; buildings stay put.
static func motion_of(o: Dictionary) -> String:
	if o.get("stray", false):
		return "animal"
	match Game.kind_of(o):
		"animal":
			var fam := str(Game.item_data(o["id"]).get("family", ""))
			return "bird" if fam in ["chicken", "duck", "goose", "turkey"] else "animal"
		"tree":
			return "tree"
	return ""


# ---------------------------------------------------------------- motion (FarmVille's farm was never still)


func _process(delta: float) -> void:
	_clock += delta
	_frame += 1
	var t := _clock
	var view := _visible_rect()
	var every_frame := get_global_transform_with_canvas().get_scale().x >= FULL_RATE_ZOOM
	for v in pieces.values():
		var p := v as FarmPiece
		if p.plot >= 0:
			continue
		match p.motion:
			"tree":
				p.skew = sin(t * 0.8 + p.phase) * 0.018 * wind
			"animal", "bird":
				if p.animal != null:
					_animate_animal(p, delta, view, every_frame or (_frame + p.uid) % 2 == 0)


## Moves an animal by its behaviour and redraws it in its new pose. Off screen it keeps living (so it
## isn't frozen when scrolled to) but isn't redrawn; zoomed far out, it redraws on alternate frames.
func _animate_animal(p: FarmPiece, delta: float, view: Rect2, redraw: bool) -> void:
	var a := p.animal  # FarmLife updates the mind; this only follows it
	p.position = p.base + a.offset - Vector2(0, p.lift)
	# Turning: the facing eases through zero, so the body narrows and widens the other way. Never quite
	# zero, which would make the node's transform impossible to invert.
	var face := a.shown_facing
	if absf(face) < MIN_TURN_WIDTH:
		face = MIN_TURN_WIDTH * (1.0 if a.facing > 0.0 else -1.0)
	p.scale = Vector2(face * p.flip, 1.0) * p.squash
	p.rotation = 0.0
	if not redraw or not p.visible or not view.has_point(p.position):
		return  # off screen, or drawn in 3D by its twin (Animal3D)
	# Walking, the legs need every frame; standing, only blinks, ears and tails move: a lower rate does.
	var moving := a.pose.stride > 0.02 or a.pose.hop > 0.0 or a.pose.wing > 0.0
	p.redraw_wait -= delta
	if moving or p.redraw_wait <= 0.0:
		p.redraw_wait = IDLE_REDRAW
		p.queue_redraw()


## The part of this layer that's on screen, plus a margin.
func _visible_rect() -> Rect2:
	var to_screen := get_global_transform_with_canvas()
	var screen := get_viewport_rect()
	var r := to_screen.affine_inverse() * screen
	return r.grow(CULL_MARGIN / maxf(to_screen.get_scale().x, 0.01))
