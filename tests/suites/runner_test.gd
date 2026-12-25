extends TestSuite
## The test run itself (tests/test_runner.gd): cut into pieces, it still runs every test once.

const Runner := preload("res://tests/test_runner.gd")


## A test in no piece would never run and nobody would notice (owner, 25 Dec: the run split to take less time).
func test_927_the_run_in_pieces_holds_every_test_exactly_once() -> void:
	for slow: String in ["", "skip", "only"]:
		for shares: int in [1, 2, 3]:
			var got: Array[String] = []
			for k in shares:
				got.append_array(Runner.share(k + 1, shares, slow))
			got.sort()
			_eq(got, Runner.suite_paths(), "%d shares of '%s' hold every suite once" % [shares, slow])
	var all := ""
	for path in Runner.suite_paths():
		all += FileAccess.get_file_as_string(path)
	for n: String in Runner.SLOW:
		_eq(all.count("func %s(" % n), 1, "the slow test %s is there" % n)
		_check(Runner.in_run(n, "only") and not Runner.in_run(n, "skip"), "a slow one is only among the slow")
	_check(Runner.in_run("test_1", "skip") and not Runner.in_run("test_1", "only"), "any other only among the rest")
