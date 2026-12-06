class_name TrustedClock
extends RefCounted
## The farm's clock (owner, 3 Dec: clock cheating, "solid"). On a phone that plays online (data/packs.json
## online_only), the time is the internet's, not the phone's: a HEAD request to the packs' host reads its Date,
## and from then on the clock runs on the device's monotonic timer, which the phone's settings cannot move.
## Moving the phone's clock forward, in the game or while it is closed, therefore ripens nothing.
##
## Three modes:
## - DEVICE: the phone's clock (desktop, tests, CI, a phone build without packs): as before.
## - HELD: waiting for the internet's time. It starts at a moment the game trusts (the save's time at a cold start;
##   the moment the game was paused, at a resume) and moves only with the running game's own seconds.
## - TRUSTED: the internet's time, carried forward by the monotonic timer; checked again every SYNC_EVERY.
##
## Leaving HELD for TRUSTED, the time jumps to the real one: `caught_up(from, to)` tells the game, which then does
## what loading would have done with that absence (GameState._caught_up). A later check never moves the clock
## back. A phone whose requests do reach the host but get no Date back GIVE_UP times is trusted on its own clock
## (said in the analytics); a phone with no connection stays HELD, time running only while it plays, so going
## offline and moving the clock gains nothing either.
## Part of the game state: reached as `Game.clock`.

signal caught_up(from: int, to: int)

enum Mode { DEVICE, HELD, TRUSTED }

const SYNC_EVERY := 600.0    # seconds between checks while trusted
const RETRY_EVERY := 10.0    # seconds between tries while held
const TIMEOUT := 8.0         # a check's request gives up after this
const GIVE_UP := 3           # answers without a Date before the phone's own clock is trusted
const SLACK := 2             # seconds of difference a check may find without it counting as a jump
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]  # not-ui (HTTP)
const DATE := "date:"        # not-ui (the header's name, lower case)

var mode := Mode.DEVICE
var frozen_at := -1.0         # the balance bot: the clock stands still at this unix time, so only the bot moves it
                              # (-1: it runs; real seconds leaking into a run made goal test 483 flaky, 6 Dec)
var url := ""                # where the Date is read ("" for none: DEVICE always)
var _base := 0.0             # the clock's time (unix seconds) at _base_usec
var _base_usec := 0
var _bad := 0                # answers in a row without a Date
var _asking := false
var _host: Node              # where its requests and timer live (the game)
var _timer: Timer


## The clock's time now, in seconds (a float: a fruit swells by less than a second).
func now_f() -> float:
	if frozen_at >= 0.0:
		return frozen_at
	if mode == Mode.DEVICE:
		return Time.get_unix_time_from_system()
	return _base + float(Time.get_ticks_usec() - _base_usec) / 1000000.0


## Starts checking the internet's time from `host` (a phone that plays online; nothing otherwise).
func begin(host: Node, from_url: String) -> void:
	url = from_url
	_host = host
	if url == "":
		return
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(sync)
	host.add_child(_timer)
	sync()


## Holds the clock at `at` (a time the game trusts) until the internet's time comes. Only for a clock that checks.
func hold(at: float) -> void:
	if url == "":
		return
	_put(Mode.HELD, at)


## The game was paused (the app left the screen): kept, so the time it comes back to is the trusted one.
func paused() -> void:
	if url != "" and mode != Mode.DEVICE:
		_put(Mode.HELD, now_f())


## The game came back: held where it left off, and checked at once.
func resumed() -> void:
	if url == "":
		return
	if mode != Mode.DEVICE:
		_put(Mode.HELD, _base)
	sync()


## Asks the host for its time now (one request at a time).
func sync() -> void:
	if url == "" or _host == null or _asking or not is_instance_valid(_host):
		return
	_asking = true
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	_host.add_child(http)
	var sent := Time.get_ticks_usec()
	http.request_completed.connect(func(result: int, _code: int, headers: PackedStringArray, _b: PackedByteArray) -> void:
		http.queue_free()
		_asking = false
		var half := float(Time.get_ticks_usec() - sent) / 2000000.0
		if result != HTTPRequest.RESULT_SUCCESS:
			_next(RETRY_EVERY)   # (no connection: held stays held)
			return
		var t := date_of(headers)
		if t <= 0:
			_bad += 1
			if _bad >= GIVE_UP and mode == Mode.HELD:
				if Analytics.shared != null:
					Analytics.shared.design("clock:untrusted")   # not-ui (analytics name)
				took(Time.get_unix_time_from_system())
			_next(RETRY_EVERY)
			return
		_bad = 0
		took(t + half))
	if http.request(url, [], HTTPClient.METHOD_HEAD) != OK:
		http.queue_free()
		_asking = false
		_next(RETRY_EVERY)


## The internet's time came: `t` seconds. Never moves a trusted clock back; a held one jumps to it (forward: the
## game catches up on the time that passed).
func took(t: float) -> void:
	var was := mode
	var before := now_f()
	if was == Mode.TRUSTED and t < before:
		t = before
	_put(Mode.TRUSTED, t)
	if was != Mode.TRUSTED and t > before + SLACK:
		caught_up.emit(int(before), int(t))
	_next(SYNC_EVERY)


## The Date of an HTTP answer's headers as unix seconds (0 when it has none or it cannot be read).
static func date_of(headers: PackedStringArray) -> int:
	for h in headers:
		if h.to_lower().begins_with(DATE):
			return parse_date(h.substr(DATE.length()).strip_edges())
	return 0


## "Thu, 03 Dec 2026 09:30:00 GMT" (RFC 9110's date) as unix seconds; 0 when it is not one.
static func parse_date(s: String) -> int:
	var parts := s.split(" ", false)
	if parts.size() < 5:
		return 0
	var month := MONTHS.find(parts[2])
	var hms := parts[4].split(":")
	if month < 0 or hms.size() != 3 or not parts[1].is_valid_int() or not parts[3].is_valid_int():
		return 0
	return Time.get_unix_time_from_datetime_dict({"year": int(parts[3]), "month": month + 1, "day": int(parts[1]),
		"hour": int(hms[0]), "minute": int(hms[1]), "second": int(hms[2])})


func _put(m: Mode, at: float) -> void:
	mode = m
	_base = at
	_base_usec = Time.get_ticks_usec()


func _next(seconds: float) -> void:
	if _timer != null and is_instance_valid(_timer) and _timer.is_inside_tree():
		_timer.start(seconds)
