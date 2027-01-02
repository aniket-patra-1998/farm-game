extends Node
## Runs the game's own tests for the test proof (tools/test_proof/run.sh), in its copy of the game:
##   -- --proof=map --part=1/2     each test once: which functions it uses, how long it takes, whether it passes
##   -- --proof=break --part=1/2   each function in turn does nothing, and the tests closest to it are run: does one
##                                 notice? Goes on from where it was stopped (proof_out/), so a hang or a crash
##                                 costs one function: run.sh starts it again, and it counts as noticed.
##   -- --proof=point --part=1/2   some functions broken again before every test that uses them: does why.py name
##                                 them?

const RUNNER := preload("res://tests/test_runner.gd")
const OUT := "res://proof_out/"
const TESTS_MOST := 8          # this many of a function's tests are tried, the closest first..
const SECONDS_MOST := 12.0     # ..while they take no longer than this together..
const AGAIN_SECONDS := 60.0    # ..and this the second time round (report.py `again`)

var errors := 0
var _functions: Array
var _part := [1, 1]


class Errors extends Logger:
	var of: Node

	func _log_error(_f: String, _file: String, _line: int, _code: String, _why: String, _editor: bool, type: int,
			_back: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_SCRIPT:
			of.set_deferred("errors", int(of.errors) + 1)
			of.errors += 1


func _ready() -> void:
	_functions = JSON.parse_string(FileAccess.get_file_as_string("res://proof_functions.json"))
	Release.whole = true
	Season.active = false
	Game.starter_scenery = false
	BuildTimers.take_time = false
	Balance.remote_on = false
	Balance.reload()
	var log_to := Errors.new()
	log_to.of = self
	OS.add_logger(log_to)
	var mode := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--proof="):
			mode = arg.trim_prefix("--proof=")
		elif arg.begins_with("--part="):
			_part = Array(arg.trim_prefix("--part=").split("/")).map(func(s: String) -> int: return int(s))
	if mode == "map":
		await _map()
	else:
		await _break(mode)
	OS.remove_logger(log_to)
	get_tree().quit()


## Runs test `n` of `path`. Returns [whether it passed, its seconds].
func _run(path: String, n: String) -> Array:
	var suite := (load(path) as GDScript).new() as TestSuite
	suite.name = path.get_file().get_basename()
	add_child(suite)
	suite.current = n
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	AnimalBehaviour.hour = 12.0
	var had := errors
	var began := Time.get_ticks_msec()
	await suite.call(n)
	var ok := suite.failures.is_empty() and errors == had and suite.checks > 0
	suite.queue_free()
	await get_tree().process_frame
	return [ok, (Time.get_ticks_msec() - began) / 1000.0]


func _map() -> void:
	var out := FileAccess.open(OUT + "map_%d.jsonl" % _part[0], FileAccess.WRITE)
	for path in RUNNER.share(_part[0], _part[1], "skip"):
		var script := load(path) as GDScript
		var names: Array = RUNNER.test_names(script.new())
		for n: String in names:
			if not RUNNER.in_run(n, "skip"):
				continue
			Proof.used.fill(0)
			var got: Array = await _run(path, n)
			var used := []
			for k in Proof.used.size():
				if Proof.used[k] == 1:
					used.append(k)
			out.store_line(JSON.stringify({"path": path, "test": n, "ok": got[0], "seconds": got[1], "used": used}))
			out.flush()
	out.store_line("done")


## Function `n` broken before every one of `tests`: which of them fail (report.py `pointed`).
func _failed(n: int, tests: Array) -> Array:
	var failed := []
	for t: Dictionary in tests:
		Proof.says = false
		Proof.broken = n
		var got: Array = await _run(t["path"], t["test"])
		Proof.broken = -1
		if not got[0]:
			failed.append(t["test"])
	return failed


func _break(mode: String) -> void:
	var work: Array = JSON.parse_string(FileAccess.get_file_as_string(OUT + "work.json"))
	var done_path := OUT + "%s_%d.jsonl" % [mode, _part[0]]
	var done := {}
	if FileAccess.file_exists(done_path):
		for line in FileAccess.get_file_as_string(done_path).split("\n", false):
			var r: Dictionary = JSON.parse_string(line)
			done["%d %s" % [int(r["n"]), r.get("round", "")]] = true
	var out := FileAccess.open(done_path, FileAccess.READ_WRITE if FileAccess.file_exists(done_path) else FileAccess.WRITE)
	out.seek_end()
	for k in work.size():
		var n := int(work[k]["n"])
		if k % int(_part[1]) != int(_part[0]) - 1 or done.has("%d %s" % [n, work[k].get("round", "")]):
			continue
		var now := FileAccess.open(OUT + "now_%d" % _part[0], FileAccess.WRITE)
		now.store_string(str(n))
		now.close()
		if work[k].has("all"):
			out.store_line(JSON.stringify({"n": n, "failed": await _failed(n, work[k]["tests"]), "round": ""}))
			out.flush()
			get_tree().quit(3)   # (each one in a fresh game)
			return
		var by := ""
		var tried := 0
		for answer in ([false, true] if _functions[n][3] else [false]):
			var spent := 0.0
			for t: Dictionary in work[k]["tests"]:
				if spent > (AGAIN_SECONDS if work[k].has("again") else SECONDS_MOST):
					break
				Proof.says = answer
				Proof.broken = n
				var got: Array = await _run(t["path"], t["test"])
				Proof.broken = -1
				spent += float(got[1])
				tried += 1
				if not got[0]:
					by = t["test"]
					break
			if by != "":
				break
		var poisoned := false
		if by != "":   # (the same test with nothing broken: else what was broken has left its mark, and a fresh start is due)
			for t: Dictionary in work[k]["tests"]:
				if t["test"] == by:
					poisoned = not (await _run(t["path"], t["test"]))[0]
		out.store_line(JSON.stringify({"n": n, "by": by, "tried": tried, "again": work[k].has("again"),
			"round": work[k].get("round", "")}))
		out.flush()
		if poisoned:
			get_tree().quit(3)
			return
	var end := FileAccess.open(OUT + "done_%d" % _part[0], FileAccess.WRITE)
	end.store_string("done")
