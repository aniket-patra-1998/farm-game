class_name SlowLook
extends RefCounted
## A small look taken every so often (a count on a button, a clock's words). Looks with the same pace, all started in
## the frame the interface is built, came due in the same frame ever after: five of them stalled a full farm once a
## second. Each starts at its own part of its pace instead, so they are spread over it.

const GOLDEN := 0.618034   # (each next share of the pace lands far from all before it)

static var _nth := 0


## Under `owner`: `look` every `seconds`, the first one somewhere inside them.
static func every(owner: Node, seconds: float, look: Callable) -> Timer:
	_nth += 1
	var timer := Timer.new()
	timer.wait_time = seconds * (1.0 - 0.9 * fposmod(_nth * GOLDEN, 1.0))
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		if not is_equal_approx(timer.wait_time, seconds):
			timer.start(seconds)
		look.call())
	owner.add_child(timer)
	return timer
