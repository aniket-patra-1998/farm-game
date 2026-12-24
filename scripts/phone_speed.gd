class_name PhoneSpeed
extends Node
## Asks an Android phone for the speed it has (owner, 24 Dec: "boost the performance and fps"). Two things a phone does
## not do by itself:
## - The screen's rate. Since Android 15 a game starts at 60 Hz unless it asks for more, and the engine reads the
##   screen's rate once, as it opens, and never draws faster than that: a 120 Hz phone stayed at 60 however light the
##   farm. `ask` asks for the rate the player's frame rate wants (the screen's best on Auto), and once the screen has
##   changed has the engine look again.
## - Its clocks. A phone that sees a game idle between frames slows its chip down until the frames are late: a Galaxy
##   S26 took 14 ms for the farm it draws in 8. Each frame's work is told to Android's performance hints beside the
##   time it has, so the chip runs as fast as the frame needs and no faster.
## Everything here is Java's, called by name: a phone without one of them (an older Android) is left as it was.

const RUNTIME := "AndroidRuntime"   # not-ui (Godot's Android runtime plugin)
const VERSION := "android.os.Build$VERSION"   # not-ui
const CONTENT := 16908290       # android.R.id.content: the view our own is in
const SDK_SURFACE_RATE := 31    # Android 12: Surface.setFrameRate that may change the screen's mode; and the hints
const SDK_WORK := 35            # Android 15: the hints hear of the graphics chip's work too
const ANY_CHANGE := 1           # Surface.CHANGE_FRAME_RATE_ALWAYS (not only where the change can't be seen)
const LEAST_HZ := 60.0          # never asked below this: a farm capped at 30 is shown twice, evenly
const LOOKS := 12               # how often it looks whether the screen has changed, and how long apart
const LOOK_EVERY := 0.25
const FASTER := 1.05            # the screen is faster than what the engine draws at by this much: look again
const MS_NS := 1000000.0

static var hinting := true      # whether frames are told (the phone benchmark times the farm without, too)

static var best_hz := 0.0        # the fastest the screen can run (0: not known, or not a phone)

static var _one: PhoneSpeed

var _sdk := 0
var _activity: Object
var _drawn_at := 0.0            # the screen's rate the engine last read
var _looks := 0
var _wait := 0.0
var _hints: Object              # android.os.PerformanceHintManager.Session, or null
var _work: Object               # android.os.WorkDuration (SDK_WORK), or null
var _target_ns := 0
var _viewport := RID()


## Starts it under `parent` on an Android phone (once).
static func start_in(parent: Node) -> void:
	if OS.get_name() != "Android" or _one != null:   # not-ui
		return
	_one = PhoneSpeed.new()
	_one.name = "PhoneSpeed"   # not-ui
	parent.add_child(_one)


## The frame rate the game wants has changed (Quality.apply_frame_cap).
static func ask_again() -> void:
	if _one != null:
		_one.ask()


## Whether the frames' render times are read here (AutoQuality leaves them on then).
static func reads_times() -> bool:
	return _one != null and _one._hints != null


## The rate to ask of a screen that has `modes` (Hz) for a game capped at `cap` frames a second (0: none): the slowest
## that shows them all, or its best.
static func rate_for(modes: Array, cap: int) -> float:
	var best := 0.0
	for hz: float in modes:
		best = maxf(best, hz)
	if cap <= 0:
		return best
	var out := best
	for hz: float in modes:
		if hz * FASTER >= maxf(cap, LEAST_HZ):
			out = minf(out, hz)
	return out


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_viewport = get_viewport().get_viewport_rid()
	var runtime: Object = Engine.get_singleton(RUNTIME) if Engine.has_singleton(RUNTIME) else null
	_activity = runtime.call("getActivity") if runtime != null else null   # not-ui (a Java method)
	var version: Object = JavaClassWrapper.wrap(VERSION)
	_sdk = int(version.get("SDK_INT")) if version != null else 0   # not-ui
	_drawn_at = DisplayServer.screen_get_refresh_rate()
	if _activity == null or _sdk < SDK_SURFACE_RATE:
		set_process(false)
		return
	ask()


func _exit_tree() -> void:
	if _one == self:
		_one = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and _activity != null and _sdk >= SDK_SURFACE_RATE:
		_drawn_at = 0.0   # (back from another app: a new surface, which has asked for nothing)
		ask.call_deferred()


## Asks the screen for the rate the game wants now, and watches for it to come.
func ask() -> void:
	if _activity == null or _sdk < SDK_SURFACE_RATE:
		return
	var surface := _surface()
	var modes := _modes()
	best_hz = rate_for(modes, 0)
	var hz := rate_for(modes, Engine.max_fps)
	if surface == null or hz <= 0.0:
		return
	surface.call("setFrameRate", hz, 0, ANY_CHANGE)   # not-ui (Java; 0: the default way of fitting a rate)
	print("PHONE_SPEED asked %.0f Hz of %s, now %.0f" % [hz, modes, DisplayServer.screen_get_refresh_rate()])
	_looks = LOOKS
	_wait = LOOK_EVERY


func _process(delta: float) -> void:
	if _looks > 0:
		_wait -= delta
		if _wait <= 0.0:
			_wait = LOOK_EVERY
			_looks -= 1
			_look()
	_tell()


## Whether the screen now runs faster than the engine draws: the engine reads its rate again (it does when the way it
## waits for the screen is set, even to what it was).
func _look() -> void:
	var hz := DisplayServer.screen_get_refresh_rate()
	if hz > _drawn_at * FASTER:
		_drawn_at = hz
		DisplayServer.window_set_vsync_mode(DisplayServer.window_get_vsync_mode())
		print("PHONE_SPEED the screen runs at %.0f Hz" % hz)
	_aim(hz)


## Tells the hints how long a frame may take at `hz` (or at the game's own cap, when that is lower).
func _aim(hz: float) -> void:
	var fps := minf(hz, Engine.max_fps) if Engine.max_fps > 0 else hz
	if fps <= 0.0:
		return
	var ns := int(1000.0 * MS_NS / fps)
	if ns == _target_ns:
		return
	_target_ns = ns
	if _hints != null:
		_hints.call("updateTargetWorkDuration", ns)   # not-ui (Java)
		return
	var manager: Object = _activity.call("getSystemService", "performance_hint")   # not-ui (Java)
	if manager == null:
		return
	var own: int = JavaClassWrapper.wrap("android.os.Process").call("myTid")   # not-ui (Java: this very thread)
	_hints = manager.call("createHintSession", PackedInt32Array([own]), ns)   # not-ui (Java)
	if _hints != null and _sdk >= SDK_WORK:
		var made: Object = JavaClassWrapper.wrap("android.os.WorkDuration")   # not-ui
		_work = made.call("WorkDuration") if made != null else null   # not-ui (Java: its constructor)
	if _hints != null:
		RenderingServer.viewport_set_measure_render_time(_viewport, true)   # (what `_tell` tells)
	print("PHONE_SPEED hints %s, %.1f ms a frame" % ["on" if _hints != null else "none", ns / MS_NS])


## Tells the hints what the last frame's work took.
func _tell() -> void:
	if _hints == null or not hinting:
		return
	var cpu := FrameClock.process_ms() + RenderingServer.viewport_get_measured_render_time_cpu(_viewport) \
		+ RenderingServer.get_frame_setup_time_cpu()
	if cpu <= 0.0:
		return
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(_viewport)
	if _work == null or gpu <= 0.0:
		_hints.call("reportActualWorkDuration", int(maxf(cpu, gpu) * MS_NS))   # not-ui (Java)
		return
	# (The two halves overlap: a frame's chip work is under way while the next is made ready.)
	_work.call("setWorkPeriodStartTimestampNanos", Time.get_ticks_usec() * 1000 - int(cpu * MS_NS))   # not-ui (Java)
	_work.call("setActualTotalDurationNanos", int(maxf(cpu, gpu) * MS_NS))   # not-ui (Java)
	_work.call("setActualCpuDurationNanos", int(cpu * MS_NS))   # not-ui (Java)
	_work.call("setActualGpuDurationNanos", int(gpu * MS_NS))   # not-ui (Java)
	_hints.call("reportActualWorkDuration", _work)   # not-ui (Java)


## The rates the screen can run at (Hz), at the size it is now.
func _modes() -> Array:
	var out: Array = []
	var display: Object = _activity.call("getDisplay")   # not-ui (Java)
	if display == null:
		return out
	var now: Object = display.call("getMode")   # not-ui (Java)
	for mode: Object in display.call("getSupportedModes"):   # not-ui (Java)
		if now == null or int(mode.call("getPhysicalWidth")) == int(now.call("getPhysicalWidth")):   # not-ui (Java)
			out.append(float(mode.call("getRefreshRate")))   # not-ui (Java)
	return out


## The surface the game draws on (null when there is none yet).
func _surface() -> Object:
	var waiting: Array[Object] = [_activity.call("findViewById", CONTENT)]   # not-ui (Java)
	while not waiting.is_empty():
		var view: Object = waiting.pop_front()
		if view == null:
			continue
		if view.call("has_java_method", "getHolder"):   # not-ui (Java)
			var holder: Object = view.call("getHolder")   # not-ui (Java)
			var surface: Object = holder.call("getSurface") if holder != null else null   # not-ui (Java)
			return surface if surface != null and bool(surface.call("isValid")) else null   # not-ui (Java)
		if view.call("has_java_method", "getChildCount"):   # not-ui (Java)
			for k in int(view.call("getChildCount")):   # not-ui (Java)
				waiting.append(view.call("getChildAt", k))   # not-ui (Java)
	return null
