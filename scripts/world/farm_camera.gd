class_name FarmCamera
extends Camera2D
## The farm camera: eased zoom that keeps the point under the cursor or fingers still, panning that
## glides on after you let go and slows naturally, and soft edges: you can pull a little past the end
## of the land, and it springs back. Everything is frame-rate independent (exponential easing).
##
## Main feeds it input (pan_by, zoom_by, begin_drag, end_drag); bounds come from area_provider.

const ZOOM_EASE := 14.0      # how quickly zoom catches up with its target (per second)
const FRICTION := 5.5        # how quickly a glide slows down (per second)
const SPRING := 10.0         # how quickly it springs back inside the edges (per second)
const STRETCH := 0.35        # how much a drag past the edge still moves (rubber band)
const GO_SHORT := 0.4        # seconds the shortest journey takes (glide)..
const GO_LONG := 0.95        # ..and the longest..
const GO_SCREENS := 1.2      # ..one of this many screens or more
const MOST_STEP := 0.05      # a journey moves on by at most this much of a frame: a long frame never makes it jump
const LEAN_FILL := 0.75      # what the view leans to fills this much of its room..
const LEAN_CLOSER := 1.5     # ..coming at most this much closer for it
const LEAN_ROOM := 14.0      # px kept clear round what the view leans to
const MIN_GLIDE := 8.0       # glides slower than this (px/s on screen) stop

var min_zoom := 0.2
var max_zoom := 2.0
var target_zoom := 1.0
var top_margin := 0.0        # screen px covered by the top bar
var bottom_margin := 0.0     # screen px covered by the toolbar
var area_provider: Callable  # () -> Rect2: the world area the view may show

var _focus := Vector2.ZERO   # screen point a zoom is anchored to
var _velocity := Vector2.ZERO  # world units per second, while gliding
var _going := false          # on its way to `_goal` (go_to); any touch of the view ends the journey
var _from := Vector2.ZERO
var _from_zoom := 1.0
var _goal := Vector2.ZERO
var _seconds := 1.0
var _share := 1.0            # how much of the journey is behind it
var _settling := false       # it only slows down (the farm just uncovered), rather than setting off gently too
var _leaning := false        # it made way for a panel (lean), and goes back when that closes..
var _home := Vector2.ZERO    # ..to here, unless the player moves the view meanwhile..
var _home_zoom := 1.0
var _home_margin := 0.0      # ..with the room the tools take below
var _dragging := false
var _last_pan_msec := 0


## Jumps straight to a view, with no easing or glide.
func snap(world_pos: Vector2, z: float) -> void:
	target_zoom = clampf(z, min_zoom, max_zoom)
	zoom = Vector2(target_zoom, target_zoom)
	position = world_pos
	_velocity = Vector2.ZERO
	_taken()


## Travels to a place on its own (the Next ready button), zooming in to at least `least_zoom` on the way so what it
## went to can be seen. A drag, a pinch or a snap ends the journey where it is.
func go_to(world_pos: Vector2, least_zoom := 0.0) -> void:
	var z := maxf(target_zoom, least_zoom)
	var far := position.distance_to(world_pos) * zoom.x / maxf(get_viewport_rect().size.x, 1.0)
	glide(world_pos, z, lerpf(GO_SHORT, GO_LONG, clampf(far / GO_SCREENS, 0.0, 1.0)))


## Travels to `world_pos` at zoom `z` in `seconds`: it sets off gently and arrives gently, or, `settling`, is on its
## way already and only comes to rest. Every journey of the view is this one, so they all feel alike.
func glide(world_pos: Vector2, z: float, seconds: float, settling := false) -> void:
	_from = position
	_from_zoom = zoom.x
	target_zoom = clampf(z, min_zoom, max_zoom)
	var lo_hi := _limits(target_zoom)   # (never sent past the edge, to be sprung back after arriving)
	_goal = world_pos.clamp(lo_hi[0], lo_hi[1]) if lo_hi.size() == 2 else world_pos
	_seconds = maxf(seconds, 0.01)
	_share = 0.0
	_settling = settling
	_going = true
	_velocity = Vector2.ZERO


## Moves over just enough that `box` (world) stands clear in `free` (the screen px a panel leaves; `below` of them
## it takes at the bottom), a little closer when it is small there and further out when it is too big; `stand_up`
## goes back. What stands clear already moves nothing.
func lean(box: Rect2, free: Rect2, below: float) -> void:
	if not _leaning:
		_leaning = true
		_home = _goal if _going else position
		_home_zoom = target_zoom
		_home_margin = bottom_margin
	bottom_margin = maxf(below, _home_margin)   # (the land may be pulled up as far as the panel is high)
	var room := free.grow(-LEAN_ROOM)
	var fits := minf(room.size.x / maxf(box.size.x, 1.0), room.size.y / maxf(box.size.y, 1.0))
	var z := clampf(clampf(fits * LEAN_FILL, _home_zoom, _home_zoom * LEAN_CLOSER), min_zoom,
		maxf(minf(fits, max_zoom), min_zoom))
	var view := get_viewport_rect().size
	var at := Rect2((box.position - _home) * z + view / 2.0, box.size * z)   # (the box on the screen, from where it was)
	var push := Vector2.ZERO
	for axis in 2:
		if at.size[axis] > room.size[axis]:
			push[axis] = room.get_center()[axis] - at.get_center()[axis]
		else:
			push[axis] = maxf(room.position[axis] - at.position[axis], 0.0) + minf(room.end[axis] - at.end[axis], 0.0)
	var to := _home - push / z
	if to.distance_to(position) * z > 1.0 or not is_equal_approx(z, zoom.x):
		go_to(to)
		target_zoom = z


## The panel it leaned for has gone: back to where the player had the view, unless they have moved it since.
func stand_up() -> void:
	if not _leaning:
		return
	_leaning = false
	bottom_margin = _home_margin
	go_to(_home)
	target_zoom = _home_zoom


## The player took the view: it stays with them.
func _taken() -> void:
	_going = false
	if _leaning:
		_leaning = false
		bottom_margin = _home_margin


func is_going() -> bool:
	return _going


func begin_drag() -> void:
	_taken()
	_dragging = true
	_velocity = Vector2.ZERO


func end_drag() -> void:
	_dragging = false
	# A finger that stopped before lifting shouldn't fling the view.
	if Time.get_ticks_msec() - _last_pan_msec > 80:
		_velocity = Vector2.ZERO


func is_dragging() -> bool:
	return _dragging


## Moves the view by a screen distance (finger or mouse movement), tracking speed for the glide.
func pan_by(screen_delta: Vector2) -> void:
	var world := screen_delta / zoom.x
	var lo_hi := _limits(zoom.x)
	# Past the edge, a drag only moves a fraction as far: the edge feels elastic.
	var next := position - world
	if lo_hi.size() == 2:
		var lo: Vector2 = lo_hi[0]
		var hi: Vector2 = lo_hi[1]
		if (next.x < lo.x and world.x > 0.0) or (next.x > hi.x and world.x < 0.0):
			world.x *= STRETCH
		if (next.y < lo.y and world.y > 0.0) or (next.y > hi.y and world.y < 0.0):
			world.y *= STRETCH
	position -= world
	var now := Time.get_ticks_msec()
	var dt := maxf(0.001, (now - _last_pan_msec) / 1000.0)
	_last_pan_msec = now
	if dt < 0.1:
		# Smoothed speed, so one jittery sample doesn't decide the glide.
		_velocity = _velocity.lerp(-world / dt, 0.5)
	else:
		_velocity = Vector2.ZERO


## Zooms by a factor around a screen point. Instant for pinches (it must follow the fingers), eased
## for the mouse wheel and buttons.
func zoom_by(factor: float, screen_pos: Vector2, instant := false) -> void:
	target_zoom = clampf(target_zoom * factor, min_zoom, max_zoom)
	_focus = screen_pos
	_taken()   # (the player's own zoom ends a journey)
	if instant:
		_apply_zoom(target_zoom)


## Screen point -> world point for the current view (the camera is centred on the view).
func to_world(screen_pos: Vector2) -> Vector2:
	var view := get_viewport_rect().size
	return position + (screen_pos - view / 2.0) / zoom.x


func _process(delta: float) -> void:
	if _going and not _dragging:
		_share = minf(_share + minf(delta, MOST_STEP) / _seconds, 1.0)
		var eased := 1.0 - pow(1.0 - _share, 4.0) if _settling \
			else _share * _share * _share * (_share * (_share * 6.0 - 15.0) + 10.0)
		var z := exp(lerpf(log(_from_zoom), log(target_zoom), eased))   # (a zoom looks even when it grows by shares)
		zoom = Vector2(z, z)
		position = _from.lerp(_goal, eased)
		if _share >= 1.0:
			_going = false
		return
	if absf(zoom.x - target_zoom) > 0.0001:
		_apply_zoom(lerpf(zoom.x, target_zoom, 1.0 - exp(-ZOOM_EASE * delta)))
	if not _dragging:
		if _velocity.length() * zoom.x > MIN_GLIDE:
			position += _velocity * delta
			_velocity *= exp(-FRICTION * delta)
		else:
			_velocity = Vector2.ZERO
		_spring_back(delta)


func _apply_zoom(z: float) -> void:
	var before := to_world(_focus)
	zoom = Vector2(z, z)
	position += before - to_world(_focus)


## Eases the view back inside its limits, and stops any glide heading further out.
func _spring_back(delta: float) -> void:
	var lo_hi := _limits(zoom.x)
	if lo_hi.size() != 2:
		return
	var lo: Vector2 = lo_hi[0]
	var hi: Vector2 = lo_hi[1]
	var inside := Vector2(clampf(position.x, lo.x, hi.x), clampf(position.y, lo.y, hi.y))
	if inside.is_equal_approx(position):
		return
	if (position.x < lo.x and _velocity.x < 0.0) or (position.x > hi.x and _velocity.x > 0.0):
		_velocity.x = 0.0
	if (position.y < lo.y and _velocity.y < 0.0) or (position.y > hi.y and _velocity.y > 0.0):
		_velocity.y = 0.0
	position = position.lerp(inside, 1.0 - exp(-SPRING * delta))


## [lo, hi] for the camera position at a zoom, or [] when there are no limits yet.
func _limits(z: float) -> Array:
	if not area_provider.is_valid():
		return []
	var area: Rect2 = area_provider.call()
	var view := get_viewport_rect().size
	area = area.grow_individual(0, top_margin / z, 0, bottom_margin / z)
	var half := view / (2.0 * z)
	var lo := area.position + half
	var hi := area.end - half
	# When the view is bigger than the area, centre on it.
	if lo.x > hi.x:
		lo.x = area.get_center().x
		hi.x = lo.x
	if lo.y > hi.y:
		lo.y = area.get_center().y
		hi.y = lo.y
	return [lo, hi]
