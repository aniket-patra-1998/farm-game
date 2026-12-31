class_name BuildingWorks
extends Node3D
## The builders at a building (owner, 31 Dec: building as an event). While it is being upgraded the building site's own
## scaffolding stands round it (BuildingModel.scaffold_round), so the farm shows what the builder is at; when it is
## done they knock, a cloud of dust goes up, and behind it stands the new building; then the scaffolding comes down.
## It hangs on the building's own node, so it moves, hides and goes with it. With Reduce motion nothing moves: it
## stands, and is gone. Our own touch (FarmVille changed the picture).

signal knocked(at: Vector3)    # a blow of the hammer: a little dust, a knock
signal unveiled(at: Vector3)   # the new building is there, behind the cloud whose middle is `at`

const TALL := &"tall"       # a scaffold's own height, kept with it (BuildingModel.scaffold_round)
const ON := &"works"        # on a building's node: its works
const UP := 0.6             # the scaffolding goes up, seconds..
const DOWN := 0.65          # ..and comes down
const KNOCKS := 3
const KNOCK_EVERY := 0.26
const CLOUD := 0.16         # the dust is up this long before the building changes behind it
const CLOUD_AT := 0.75      # its middle, as a share of the scaffolding's height
const JOLT := 0.012         # a blow moves the building this much of its size
const UNDER := 0.06         # how far under the ground it waits, past its own height

var _frame: Node3D
var _tall := 0.0
var _move: Tween
var _old: Node3D            # what the new building takes the place of, until it does


## The works at building node `at` (null: none).
static func of(at: Node3D) -> BuildingWorks:
	return at.get_meta(ON) if at != null and at.has_meta(ON) else null


## Puts the scaffolding round building `it` of `level`, `at` its node: going up, or there at once (`standing`).
static func start(at: Node3D, it: Dictionary, fp: Vector2i, level: int, standing := false) -> BuildingWorks:
	var works := BuildingWorks.new()
	var bare: Node3D = BuildingSpec.model().scaffold_round(it, fp, level)
	works._tall = float(bare.get_meta(TALL)) + UNDER
	works._frame = ModelKit.bake(bare)
	works._frame.position = Vector3(-fp.x / 2.0, 0, -fp.y / 2.0)
	works.add_child(works._frame)
	at.add_child(works)
	at.set_meta(ON, works)
	if not standing and not UiFx.calm():
		works._frame.position.y = -works._tall
		works._slide(0.0, UP, Tween.EASE_OUT)
		works._knock(at)
	return works


## Seconds from its end to the new building being seen whole (the scaffolding down): its words and fireworks wait.
static func lead() -> float:
	return 0.0 if UiFx.calm() else KNOCKS * KNOCK_EVERY + CLOUD + DOWN


## Done: the last blows and a cloud, then `new` stands where `old` did (freed), and the scaffolding comes down.
func unveil(old: Node3D, new: Node3D) -> void:
	new.visible = false
	_old = old
	new.tree_exiting.connect(_drop_old)   # (moved or sold meanwhile: the old one goes too)
	if _move != null:
		_move.kill()   # (still going up: up now)
	_frame.position.y = 0.0
	_knock(old)
	_move.tween_callback(func() -> void: unveiled.emit(global_position + Vector3(0, _tall * CLOUD_AT, 0)))
	_move.tween_interval(CLOUD)
	_move.tween_callback(func() -> void:
		reparent(new, false)
		new.set_meta(ON, self)
		new.visible = true
		_drop_old()
		take_down())


func _drop_old() -> void:
	if is_instance_valid(_old):
		_old.queue_free()
	_old = null


## The scaffolding sinks away and is gone.
func take_down() -> void:
	get_parent().remove_meta(ON)
	if UiFx.calm():
		queue_free()
		return
	_slide(-_tall, DOWN, Tween.EASE_IN)
	_move.tween_callback(queue_free)


func _slide(to: float, seconds: float, easing: Tween.EaseType) -> void:
	_move = create_tween()
	_move.tween_property(_frame, "position:y", to, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(easing)


## A few blows of the hammer: each shakes `at` a very little.
func _knock(at: Node3D) -> void:
	if _move == null or not _move.is_valid():
		_move = create_tween()
	for k in KNOCKS:
		_move.tween_callback(func() -> void: knocked.emit(global_position))
		_move.tween_property(at, "scale", Vector3(1.0 + JOLT, 1.0 - JOLT, 1.0 + JOLT), KNOCK_EVERY * 0.3)
		_move.tween_property(at, "scale", Vector3.ONE, KNOCK_EVERY * 0.7)
