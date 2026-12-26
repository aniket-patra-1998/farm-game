class_name YardTurns
extends RefCounted
## Whose turn it is to be lively (owner, 26 Dec: "is the game able to handle all of that workload efficiently?"). All
## the homes on the screen share one budget. The ones nearest its middle, up to so many animals in all, move as ever;
## the others move more calmly: those standing about are posed half as often, and only the nearest homes of wild ones
## begin a new show (one that has begun is always played to its end). With few homes in view every one is near, and
## nothing is different. What a home does with it: BuildingFill, ZooLife, StageLife, Animal3D.

const FULL := Animal3D.FULL_RATE   # so many animals move as ever; the nearest home always does
const SHOWS := 2             # so many homes of wild ones may begin a show
const RANK_EVERY := 0.25     # seconds between two looks at which are nearest
const KEEPS := 0.8           # one that is near counts this much nearer: a small pan does not swap two homes
const CALM_LEAST := 6.0      # a calm animal is still posed this many times a second

static var calm_turns := 2   # how many of its turns a calm one standing about waits (1 when frames are slow)
static var _homes: Array[BuildingFill] = []
static var _next := 0


static func join(home: BuildingFill) -> void:
	_homes.append(home)


static func leave(home: BuildingFill) -> void:
	_homes.erase(home)


## Each home asks each frame; one look in RANK_EVERY ranks them all.
static func look(cam: Camera3D) -> void:
	var now := Time.get_ticks_msec()
	if now < _next:
		return
	_next = now + int(RANK_EVERY * 1000.0)
	calm_turns = calm_at(Engine.get_frames_per_second())
	rank(cam)


## The homes in sight, the nearest to the middle of `cam`'s view first, are told who is near and who may begin a show.
static func rank(cam: Camera3D) -> void:
	var eye := cam.get_camera_transform().affine_inverse()
	var row: Array = []
	for home in _homes:
		if home.in_sight:
			var p := eye * home.middle()
			row.append([Vector2(p.x, p.y).length() * (KEEPS if home.near else 1.0), home])
		else:
			home.near = true   # (coming into view it moves as ever until the next look)
			home.may_show = true
	row.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var moving := 0
	var shows := 0
	for one: Array in row:
		var home: BuildingFill = one[1]
		var many := home.moving()
		home.near = moving == 0 or moving + many <= FULL
		moving += many
		if home.zoo() != null:
			home.may_show = shows < SHOWS
			shows += 1


## How many turns a calm animal waits at `fps` frames a second: none more where it would be posed too seldom.
static func calm_at(fps: float) -> int:
	return 2 if fps <= 1.0 or fps / (Animal3D.MAX_STRIDE * Animal3D.pace * 2.0) >= CALM_LEAST else 1
