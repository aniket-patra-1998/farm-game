class_name SnowDrift
extends Control
## While it snows (or in Leaf Fall, with a leaf: `LOOKS`), now and then a big snowflake drifts down the screen
## (owner, 5 Dec: "fall on the screen every now and then like a nice smooth animation"): it sways side to side and
## rocks as it falls, and a tap catches it into its collection (FindsSystem's drifting finds, data/finds.json
## `snowflake`, `autumn_leaf`); one left alone drifts off the bottom. One at a time, never over a panel; the kinds and
## how often are the data's.

# What falls (a weather's look) -> the weather its finds drift in.
const LOOKS := {"snow": "snow", "leaves": "leaf_fall"}
const SNOWING := 0.3          # how hard it must fall for them to drift down
const FIRST_WAIT := 6.0       # seconds into a snowfall before the first
const FALL_SECONDS := 11.0    # top to bottom
const SIZE := 84.0            # px across, before the interface's scale
const SWAY_PX := 44.0         # how far it sways either side
const SWAY_SECONDS := 3.6     # one sway there and back
const ROCK := 0.32            # radians it rocks either way as it sways
const FADE_IN := 0.8          # seconds it takes to show
const CAUGHT_SECONDS := 0.35  # the pop when it is caught
const CAUGHT_GROW := 1.7

var hud: FarmHud
var _family := ""
var _wait := FIRST_WAIT
var _flake: TextureButton
var _kind := ""
var _t := 0.0
var _from_x := 0.0
var _beat := 0.0              # where in its sway it starts (each flake its own)
var _rng := RandomNumberGenerator.new()


func _init(owner: FarmHud) -> void:
	hud = owner
	name = "SnowDrift"   # not-ui
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()


func _process(delta: float) -> void:
	if _flake != null:
		_fall(delta)
		return
	if not _snowing() or _busy():
		_wait = maxf(_wait, FIRST_WAIT)
		return
	_wait -= delta
	if _wait > 0.0:
		return
	var every := Game.finds.drift_every(_family)
	_wait = _rng.randf_range(every.x, every.y)
	var kind := Game.finds.drift_next(_family)
	if not kind.is_empty():
		drop(str(kind["id"]))


## Whether it snows (or leaves fall) hard enough for its finds to drift, with a family that drifts in it.
func _snowing() -> bool:
	if not Release.on("weather_life"):
		return false
	for look: String in LOOKS:
		if float(Game.weather().get(look, 0.0)) >= SNOWING:
			_family = Game.finds.drift_family(LOOKS[look])
			return _family != ""
	return false


## A panel, the daily login or a loading cover is over the farm: no flake falls on it.
func _busy() -> bool:
	return hud.book.is_open() or hud.login.is_open() or LoadingCover.covering > 0


## Lets a flake (or leaf) of `kind_id` drift down from the top, somewhere across the screen.
func drop(kind_id: String) -> void:
	_family = Game.finds.family_of(kind_id)
	_kind = kind_id
	var side := SIZE * UiTheme.scale()
	_flake = TextureButton.new()
	_flake.texture_normal = ItemIcons.of(kind_id)
	_flake.ignore_texture_size = true
	_flake.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_flake.size = Vector2(side, side)
	_flake.pivot_offset = _flake.size / 2.0
	_flake.modulate.a = 0.0
	_flake.pressed.connect(_caught)
	add_child(_flake)
	var width := get_viewport_rect().size.x
	_from_x = _rng.randf_range(side + SWAY_PX, maxf(width - 2.0 * side - SWAY_PX, side + SWAY_PX))
	_beat = _rng.randf() * TAU
	_t = 0.0
	_fall(0.0)


## Where the flake is `delta` seconds on: down at an even pace, swaying and rocking, fading in at first.
func _fall(delta: float) -> void:
	_t += delta
	if _flake.disabled:
		return   # (caught: the pop plays out)
	var high := get_viewport_rect().size.y
	var share := _t / FALL_SECONDS
	if share >= 1.0:
		_gone()
		return
	var sway := sin(_t * TAU / SWAY_SECONDS + _beat)
	var reach := 0.0 if UiFx.calm() else SWAY_PX   # (calm motion: it falls straight)
	_flake.position = Vector2(_from_x + sway * reach, -_flake.size.y + (high + _flake.size.y) * share)
	_flake.rotation = 0.0 if UiFx.calm() else cos(_t * TAU / SWAY_SECONDS + _beat) * ROCK
	_flake.modulate.a = clampf(_t / FADE_IN, 0.0, 1.0)


## A tap caught it: into the collection (its moment says what it was), and it pops away.
func _caught() -> void:
	if _flake == null or _flake.disabled:
		return
	_flake.disabled = true
	Game.finds.catch_drift(_family, _kind)
	var pop := _flake.create_tween().set_parallel()
	pop.tween_property(_flake, "scale", Vector2.ONE * CAUGHT_GROW, CAUGHT_SECONDS)
	pop.tween_property(_flake, "modulate:a", 0.0, CAUGHT_SECONDS)
	pop.chain().tween_callback(_gone)


func _gone() -> void:
	if _flake != null:
		_flake.queue_free()
	_flake = null
	_kind = ""


## The flake falling now (null when none): tests and tools.
func falling() -> TextureButton:
	return _flake
