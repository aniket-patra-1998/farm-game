# gdlint: disable=max-line-length
extends "res://tools/goods/produce.gd"
## The Winery's drinks: every bottle, jug and glass of its own shape and colour.

const AT := Vector3(-0.13, 0, 0)
const GOLD := "e0b04a"


func cork(at: Vector3, r: float, high: float) -> void:
	drum(at, r, high, "c89a63", 0.0, r * 1.06)


func bottle(col: String, at := AT, s := 1.0) -> void:   # square shoulders
	group(at, Vector3.ZERO, s, func() -> void:
		turned([[0, 0], [0.108, 0], [0.118, 0.012], [0.118, 0.36], [0.112, 0.4], [0.07, 0.445], [0.046, 0.485], [0.043, 0.62], [0.05, 0.624], [0.05, 0.645], [0.0, 0.645]], col, Vector3.ZERO, 0.7, false))


func capsule(at: Vector3, col: String) -> void:
	turned([[0.046, 0.52], [0.0465, 0.626], [0.053, 0.63], [0.053, 0.655], [0.04, 0.662], [0, 0.662]], col, at, 0.3, false)


func paper(r: float, y0: float, y1: float, col: String, band: String, half := 1.15, at := AT) -> void:
	label(at, r, r, y0, y1, half, col)
	label(at, r + 0.001, r + 0.001, y0 + 0.012, y0 + 0.024, half * 0.96, band)
	label(at, r + 0.001, r + 0.001, y1 - 0.024, y1 - 0.012, half * 0.96, band)


func small_grapes(at: Vector3, col: String, s := 1.0) -> void:
	for k in 10:
		ball(at + Vector3([-3, -1, 1, 3, -2, 0, 2, -1, 1, 0][k] * 0.0105, -[0, 0, 0, 0, 1, 1, 1, 2, 2, 3][k] * 0.019, 0) * s, 0.0125 * s, col, Vector3(1, 1, 0.5), 0.1)
	leaf(at + Vector3(0, 0.012, 0), 0.045 * s, PI / 2, "5f9f3c", 0.3)


func country_red_wine() -> void:
	bottle("4a1326")
	capsule(AT, "a31d2c")
	paper(0.1195, 0.1, 0.31, "f7ecd2", "b98a2f")
	small_grapes(AT + Vector3(0, 0.235, 0.12), "6d2a78")
	beside("grapes", Vector3(0.2, 0, 0.12))


func red_table_wine() -> void:   # a carafe and a glass poured
	glass(AT, [[0, 0], [0.13, 0], [0.155, 0.03], [0.14, 0.13], [0.07, 0.24], [0.045, 0.33], [0.06, 0.4], [0.055, 0.4]], 0.012, 0.22, ["8a1530"])
	group(Vector3(0.12, 0, 0.1), Vector3.ZERO, 1.0, func() -> void:
		glass(Vector3.ZERO, [[0, 0], [0.075, 0], [0.076, 0.006], [0.012, 0.02], [0.01, 0.12], [0.05, 0.155], [0.08, 0.22], [0.066, 0.31], [0.063, 0.31]], 0.13, 0.25, ["9a1a36"]))
	beside("grapes", Vector3(0.3, 0, -0.04), 0.9)


func reserve_wine() -> void:   # lying in its crate of straw
	box(AT + Vector3(-0.25, 0, -0.14), AT + Vector3(0.27, 0.03, 0.16), "a8743f", 0.006)
	for side: Array in [[-0.14, -0.12, 0.16], [0.14, 0.16, 0.085]]:
		box(AT + Vector3(-0.25, 0, side[0]), AT + Vector3(0.27, side[2], side[1]), "b98650", 0.006)
	for x: float in [-0.25, 0.25]:
		box(AT + Vector3(x, 0, -0.14), AT + Vector3(x + 0.02, 0.16, 0.16), "b07a44", 0.006)
	for k in 46:
		var a := k * 1.9
		var at := AT + Vector3(-0.21 + 0.44 * fposmod(k * 0.618, 1.0), 0.06 + 0.03 * fposmod(k * 0.37, 1.0), -0.09 + 0.2 * fposmod(k * 0.271, 1.0))
		rod([at - Vector3(cos(a), 0.1, sin(a)) * 0.06, at + Vector3(0, 0.03, 0), at + Vector3(cos(a), 0.1, sin(a)) * 0.06], [0.005, 0.005], "ecc866" if k % 2 else "d9a93c", 0, 6)
	group(AT + Vector3(-0.25, 0.17, 0.0), Vector3(0.5, 0, -PI / 2 + 0.18), 0.92, func() -> void:
		bottle("1f3326", Vector3.ZERO)
		capsule(Vector3.ZERO, GOLD)
		paper(0.1195, 0.1, 0.3, "2b2320", GOLD, 1.3, Vector3.ZERO)
		ball(Vector3(0, 0.2, 0.12), 0.04, GOLD, Vector3(1, 1, 0.2), 0.6))
	beside("grapes", Vector3(0.26, 0, 0.19), 0.9)
	beside("cherries", Vector3(0.34, 0, -0.04), 0.7)


func plum_wine() -> void:   # a flask in wicker
	turned([[0, 0], [0.13, 0.0], [0.178, 0.07], [0.186, 0.15], [0.15, 0.25], [0.075, 0.315], [0.046, 0.37], [0.043, 0.48], [0.055, 0.49], [0.055, 0.515], [0.0, 0.515]], "5a2a86", AT, 0.7)
	for k in 9:
		var r: float = [0.145, 0.166, 0.18, 0.188, 0.192, 0.194, 0.192, 0.187, 0.178][k]
		var wave := []
		for s in 33:
			var far := r + 0.004 * (1 if (s + k) % 2 else -1)
			wave.append(AT + Vector3(cos(TAU * s / 32) * far, 0.014 + k * 0.0235, sin(TAU * s / 32) * far))
		rod(wave, [0.0135, 0.0135], "d9a75c" if k % 2 else "c8934a", 0.0, 8)
	for side: float in [-1.0, 1.0]:
		rod([AT + Vector3(0.17 * side, 0.2, 0.03), AT + Vector3(0.185 * side, 0.3, 0.02), AT + Vector3(0.1 * side, 0.37, 0.01), AT + Vector3(0.05 * side, 0.355, 0)], [0.011, 0.011], "c8934a")
	cork(AT + Vector3(0, 0.505, 0), 0.036, 0.055)
	beside("plums", Vector3(0.22, 0, 0.1), 1.05)


func _slim(col: String, seal: String, tag: String) -> void:   # tall and thin, its neck dipped in wax
	turned([[0, 0], [0.078, 0], [0.086, 0.01], [0.088, 0.25], [0.08, 0.36], [0.055, 0.46], [0.037, 0.54], [0.034, 0.68], [0.0, 0.68]], col, AT, 0.75)
	turned([[0.046, 0.575], [0.045, 0.62], [0.046, 0.69], [0.04, 0.71], [0.0, 0.712]], seal, AT, 0.5)
	for k in 6:
		var a := TAU * k / 6 + 0.3
		var out := Vector3(cos(a), 0, sin(a))
		rod([AT + out * 0.04 + Vector3(0, 0.6, 0), AT + out * 0.045 + Vector3(0, 0.57 - 0.02 * (k % 3), 0)], [0.013, 0.011], seal, 0.5, 8)
		ball(AT + out * 0.046 + Vector3(0, 0.565 - 0.02 * (k % 3), 0), 0.0125, seal, Vector3.ONE, 0.5)
	label(AT, 0.0905, 0.0895, 0.09, 0.25, 1.2, tag)
	label(AT, 0.0915, 0.0905, 0.15, 0.19, 1.2, seal)


func blackberry_wine() -> void:
	_slim("2a1838", "8a3fa0", "efe0f4")
	beside("blackberries", Vector3(0.19, 0, 0.12), 1.05)


func raspberry_wine() -> void:   # a pink bulb with a long neck and a ribbon
	turned([[0, 0], [0.11, 0], [0.155, 0.06], [0.15, 0.14], [0.08, 0.22], [0.042, 0.3], [0.036, 0.52], [0.048, 0.53], [0.048, 0.55], [0, 0.55]], "d4386a", AT, 0.75)
	cork(AT + Vector3(0, 0.54, 0), 0.034, 0.05)
	ring(AT + Vector3(0, 0.285, 0), 0.05, 0.013, "ffd6e2")
	bow(AT + Vector3(0, 0.285, 0.05), 0.08, "ffd6e2")
	label(AT, 0.163, 0.161, 0.06, 0.13, 0.75, "fff0f4")
	ball(AT + Vector3(0, 0.095, 0.166), 0.022, "d4315c", Vector3(1, 1.1, 0.4), 0.2)
	beside("raspberries", Vector3(0.2, 0, 0.12), 1.05)


func blueberry_wine() -> void:   # sea-blue, sloping shoulders, a silver top
	turned([[0, 0], [0.12, 0], [0.13, 0.012], [0.13, 0.22], [0.11, 0.33], [0.06, 0.43], [0.04, 0.5], [0.038, 0.62], [0.045, 0.625], [0.045, 0.645], [0, 0.645]], "2f4fa8", AT, 0.75)
	turned([[0.043, 0.54], [0.042, 0.62], [0.05, 0.63], [0.05, 0.655], [0, 0.665]], "d5dde6", AT, 0.6, false)
	label(AT, 0.1315, 0.1315, 0.07, 0.2, 1.2, "e6eefc")
	for k in 3:
		ball(AT + Vector3(-0.03 + 0.03 * k, 0.13 + 0.015 * (k % 2), 0.132), 0.021, "3f55b5", Vector3(1, 1, 0.4), 0.3)
	beside("blueberries", Vector3(0.21, 0, 0.12), 1.1)


func fruit_wine() -> void:   # a green globe in a rope net
	turned([[0, 0], [0.09, 0], [0.19, 0.11], [0.19, 0.19], [0.1, 0.3], [0.045, 0.34], [0.045, 0.43], [0.055, 0.44], [0, 0.44]], "4fa88a", AT, 0.75)
	cork(AT + Vector3(0, 0.43, 0), 0.04, 0.05)
	for k in 8:
		for way: float in [-1.0, 1.0]:
			var line := []
			for j in 7:
				var t := j / 6.0
				var a := TAU * k / 8 + way * t * 1.3
				var r: float = [0.1, 0.165, 0.2, 0.2, 0.165, 0.11, 0.052][j]
				line.append(AT + Vector3(cos(a) * r, [0.0, 0.06, 0.12, 0.18, 0.24, 0.295, 0.34][j], sin(a) * r))
			rod(line, [0.006, 0.006], "ecd9ac", 0, 6)
	ring(AT + Vector3(0, 0.345, 0), 0.052, 0.01, "ecd9ac")
	beside("blueberries", Vector3(0.18, 0, 0.16), 0.95)
	beside("raspberries", Vector3(0.3, 0, 0.0), 0.95)


func berry_wine() -> void:   # a stout red bottle, tag on a string
	turned([[0, 0], [0.14, 0], [0.15, 0.015], [0.15, 0.25], [0.12, 0.31], [0.05, 0.35], [0.045, 0.46], [0.058, 0.47], [0.058, 0.5], [0, 0.5]], "a8183a", AT, 0.75)
	cork(AT + Vector3(0, 0.49, 0), 0.04, 0.055)
	twine(AT + Vector3(0, 0.4, 0), 0.052)
	rod([AT + Vector3(0.03, 0.4, 0.045), AT + Vector3(0.06, 0.34, 0.12), AT + Vector3(0.06, 0.28, 0.155)], [0.004, 0.004], "b98b5a", 0, 6)
	group(AT + Vector3(0.05, 0.2, 0.162), Vector3(0, 0.3, 0.15), 1.0, func() -> void:
		slab([Vector2(-0.055, -0.08), Vector2(0.055, -0.08), Vector2(0.055, 0.05), Vector2(0.025, 0.085), Vector2(-0.025, 0.085), Vector2(-0.055, 0.05)], 0.004, "f3e4c4", 0.002)
		ball(Vector3(0, -0.015, 0.006), 0.026, "b3152f", Vector3(1, 1, 0.3), 0.2))
	beside("cranberries", Vector3(0.22, 0, 0.13), 1.15)


func golden_corn_cordial() -> void:   # a cut decanter with a big stopper
	group(AT, Vector3(0, 0.35, 0), 1.0, func() -> void:
		box(Vector3(-0.13, 0, -0.09), Vector3(0.13, 0.25, 0.09), "ffcf3f", 0.03, 0.8)
		for k in 5:
			box(Vector3(-0.11 + 0.047 * k, 0.03, 0.088), Vector3(-0.078 + 0.047 * k, 0.21, 0.096), "ffe48a", 0.004, 0.8)
		turned([[0.09, 0.24], [0.045, 0.28], [0.04, 0.33], [0.055, 0.34], [0.055, 0.355], [0, 0.355]], "ffdd6a", Vector3.ZERO, 0.8)
		ModelKit.facet_ball(root, Vector3(0, 0.42, 0), 0.07, paint("fff0b0", 0.9)))
	beside("corn", Vector3(0.2, 0, 0.12), 1.15)


func cucumber_wine() -> void:   # pale green, spirals of cucumber inside
	turned([[0, 0], [0.1, 0], [0.11, 0.012], [0.11, 0.34], [0.07, 0.42], [0.042, 0.47], [0.04, 0.58], [0.05, 0.585], [0.05, 0.605], [0, 0.605]], "c9e6a0", AT, 0.8)
	for k in 7:
		var a := -1.2 + 0.4 * k
		group(AT + Vector3(sin(a) * 0.112, 0.06 + 0.042 * k, cos(a) * 0.112), Vector3(PI / 2, 0, 0) + Vector3(0, a, 0), 1.0, func() -> void:
			drum(Vector3(0, -0.006, 0), 0.046, 0.012, "4f8a2c", 0.2)
			drum(Vector3(0, -0.007, 0), 0.04, 0.0145, "e9f7c0", 0.2))
	turned([[0.045, 0.52], [0.044, 0.59], [0.054, 0.6], [0.054, 0.615], [0, 0.62]], "3f7f3a", AT, 0.3, false)
	beside("cucumber", Vector3(0.21, 0, 0.12), 1.1)


func pumpkin_vinegar() -> void:   # a square bottle with a wire stopper
	box(AT + Vector3(-0.11, 0, -0.11), AT + Vector3(0.11, 0.34, 0.11), "f09a2c", 0.035, 0.8)
	turned([[0.1, 0.325], [0.08, 0.36], [0.045, 0.39], [0.04, 0.47], [0.05, 0.475], [0.05, 0.5], [0, 0.5]], "f09a2c", AT, 0.8)
	turned([[0.04, 0.498], [0.045, 0.505], [0.04, 0.515], [0.0, 0.515]], "d2402c", AT, 0.2, false)
	turned([[0.03, 0.51], [0.038, 0.53], [0.03, 0.56], [0, 0.57]], "fbf7ee", AT, 0.6)
	for side: float in [-1.0, 1.0]:
		rod([AT + Vector3(0.0, 0.545, 0.036), AT + Vector3(0.05 * side, 0.53, 0.02), AT + Vector3(0.062 * side, 0.47, 0.0), AT + Vector3(0.05 * side, 0.43, 0.0)], [0.005, 0.005], "b9c2ca", 0.6, 8)
	box(AT + Vector3(-0.08, 0.08, 0.1), AT + Vector3(0.08, 0.24, 0.1135), "fbf0d6", 0.006)
	group(AT + Vector3(0, 0.115, 0.118), Vector3.ZERO, 0.22, pumpkins)
	beside("pumpkins", Vector3(0.22, 0, 0.1), 1.05)


func herbal_elixir() -> void:   # a potion, glowing green, herbs in it
	turned([[0, 0], [0.08, 0], [0.175, 0.08], [0.18, 0.15], [0.12, 0.24], [0.05, 0.28], [0.045, 0.38], [0.065, 0.4], [0.065, 0.415], [0, 0.415]], "7be08a", AT, 0.8)
	cork(AT + Vector3(0, 0.405, 0), 0.042, 0.06)
	twine(AT + Vector3(0, 0.33, 0), 0.052)
	for k in 5:
		leaf(AT + Vector3(0.0, 0.05, 0.165 - 0.01 * absf(k - 2.0)) + Vector3(0.05 * (k - 2), 0.015 * (k % 2), 0), 0.1, 0.5 * (k - 2), "2f7f3a", 1.3)
	for k in 7:
		ball(AT + Vector3(-0.07 + 0.024 * k, 0.17 + 0.012 * (k % 3), 0.155 - 0.02 * absf(k - 3.0) * 0.4), 0.011, "e2ffd6", Vector3.ONE, 0.8)
	beside("basil", Vector3(0.2, 0, 0.1), 1.05)
	beside("ginger", Vector3(0.32, 0, 0.18), 0.6)


# ---------------------------------------------------------------- saki


func _cup(at: Vector3, col: String, drink: String) -> void:
	turned([[0, 0], [0.04, 0], [0.045, 0.01], [0.065, 0.06], [0.062, 0.062], [0.05, 0.045]], col, at, 0.5, false)
	turned([[0.06, 0.05], [0, 0.05]], drink, at, 0.7, false)


func sweet_saki() -> void:   # a white flask painted with a red berry branch, its cup
	turned([[0, 0], [0.1, 0], [0.145, 0.08], [0.135, 0.18], [0.06, 0.29], [0.045, 0.34], [0.075, 0.4], [0.07, 0.4], [0.04, 0.35]], "fdfaf2", AT, 0.6)
	rod([AT + Vector3(-0.07, 0.06, 0.13), AT + Vector3(-0.02, 0.13, 0.15), AT + Vector3(0.05, 0.19, 0.126)], [0.008, 0.005], "7a4a2a", 0, 6)
	for k in 6:
		ball(AT + Vector3(-0.055 + 0.022 * k, 0.085 + 0.022 * k + 0.02 * (k % 2), 0.15 - 0.0016 * k * k), 0.019, "d8303a", Vector3(1, 1, 0.5), 0.3)
	_cup(Vector3(0.07, 0, 0.17), "d8303a", "ffe9ee")
	beside("cranberries", Vector3(0.27, 0, 0.08), 1.0)


func dry_saki() -> void:   # a dark green crock on a bamboo tray
	for k in 7:
		rod([AT + Vector3(-0.17, 0.014, -0.11 + 0.042 * k), AT + Vector3(0.3, 0.014, -0.11 + 0.042 * k)], [0.02, 0.02], "b9cf7a" if k % 2 else "a5bf62", 0.1, 10)
	turned([[0, 0.03], [0.12, 0.03], [0.13, 0.045], [0.125, 0.24], [0.06, 0.3], [0.05, 0.36], [0.065, 0.375], [0, 0.375]], "3f6a52", AT, 0.6)
	ring(AT + Vector3(0, 0.26, 0), 0.112, 0.008, "d9e6b8")
	label(AT, 0.1315, 0.1285, 0.08, 0.2, 0.55, "f3ead0")
	leaf(AT + Vector3(0, 0.1, 0.133), 0.08, 0.0, "3f6a52", 1.5)
	cork(AT + Vector3(0, 0.37, 0), 0.045, 0.04)
	_cup(Vector3(0.1, 0.03, 0.06), "3f6a52", "eef6c8")
	beside("green_tea", Vector3(0.28, 0.0, 0.16), 1.0)


# ---------------------------------------------------------------- jugs and glasses


func apple_cider() -> void:   # a two-toned stone jug
	turned([[0, 0], [0.15, 0], [0.17, 0.02], [0.17, 0.18], [0.13, 0.26], [0.055, 0.32], [0.05, 0.37], [0.062, 0.38], [0.062, 0.4], [0, 0.4]], "e9dcc2", AT, 0.5)
	turned([[0.172, 0.17], [0.134, 0.257], [0.057, 0.32], [0.053, 0.37], [0.065, 0.38], [0.065, 0.402], [0, 0.403]], "9a5428", AT, 0.5)
	rod([AT + Vector3(-0.05, 0.35, 0), AT + Vector3(-0.15, 0.36, 0), AT + Vector3(-0.17, 0.27, 0), AT + Vector3(-0.14, 0.23, 0)], [0.02, 0.018, 0.02], "9a5428", 0.5)
	cork(AT + Vector3(0, 0.4, 0), 0.045, 0.05)
	group(AT + Vector3(0, 0.05, 0.168), Vector3.ZERO, 0.55, func() -> void: apple(Vector3.ZERO))
	beside("apples", Vector3(0.24, 0, 0.1), 1.1)


func _pitcher(drink: String, full: float) -> void:
	glass(AT, [[0, 0], [0.12, 0], [0.135, 0.02], [0.145, 0.2], [0.13, 0.34], [0.14, 0.37], [0.134, 0.37]], 0.012, lerpf(0.2, 0.33, full), [drink])
	rod([AT + Vector3(-0.13, 0.33, 0), AT + Vector3(-0.235, 0.3, 0), AT + Vector3(-0.235, 0.15, 0), AT + Vector3(-0.143, 0.1, 0)], [0.015, 0.016, 0.015], "e3f2f6", 0.7)


func lemonade() -> void:
	_pitcher("ffe96a", 0.7)
	for k in 4:
		var a := -0.85 + 0.57 * k
		group(AT + Vector3(sin(a) * 0.144, 0.08 + 0.07 * (k % 2) + 0.02 * k, cos(a) * 0.144), Vector3(PI / 2, 0, 0) + Vector3(0, a, 0), 1.0, func() -> void: slice(Vector3.ZERO, 0.056, "ffd21f", "fff6b8"))
	for k in 3:
		box(AT + Vector3(-0.07 + 0.05 * k, 0.28 + 0.01 * k, -0.02 + 0.03 * (k % 2)), AT + Vector3(-0.02 + 0.05 * k, 0.33 + 0.01 * k, 0.03 + 0.03 * (k % 2)), "f6fdff", 0.01, 0.8)
	leaf(AT + Vector3(0.05, 0.33, 0.04), 0.1, 1.0, "5aa13a", 0.5)
	beside("lemons", Vector3(0.24, 0, 0.08), 1.0)


func peach_sangria() -> void:   # a wide goblet jug, fruit floating
	glass(AT, [[0, 0], [0.1, 0], [0.105, 0.01], [0.03, 0.035], [0.03, 0.06], [0.14, 0.11], [0.185, 0.2], [0.17, 0.32], [0.163, 0.32]], 0.075, 0.28, ["ff8a4c"])
	for k in 9:
		var at := strewn(k, 9, 0.14)
		ball(AT + at + Vector3(0, 0.285, 0), 0.036, ["ffc07a", "8a1f4a", "ffb648"][k % 3], Vector3(1.2, 0.7, 0.8), 0.3).rotation.y = k
	slice(AT + Vector3(0.14, 0.34, 0.06), 0.065, "ff9a1f", "ffb648", Vector3(PI / 2, 0.3, 0))
	beside("peaches", Vector3(0.25, 0, 0.12), 1.0)


func white_sangria() -> void:   # two tall stems, strawberries in them
	for p: Array in [[-0.1, -0.04, 1.0], [0.07, 0.07, 1.0]]:
		group(AT + Vector3(p[0], 0, p[1]), Vector3.ZERO, p[2], func() -> void:
			glass(Vector3.ZERO, [[0, 0], [0.075, 0], [0.076, 0.006], [0.012, 0.02], [0.011, 0.14], [0.04, 0.17], [0.075, 0.23], [0.085, 0.38], [0.081, 0.38]], 0.15, 0.335, ["f6ec9a"])
			for k in 3:
				strawberry(Vector3(0.035 * (k - 1), 0.23 + 0.03 * k, 0.074), 0.42, Vector3(0.3, 0, k))
			strawberry(Vector3(0.075, 0.385, 0.02), 0.62, Vector3(0.2, 0, -0.3)))
	beside("strawberries", Vector3(0.24, 0, 0.14), 0.95)


func honey_mead() -> void:   # a wooden tankard, foaming
	var r := func(y: float) -> float: return 0.15 - 0.02 * sin(y * 9.0)
	for k in 14:
		var a := TAU * k / 14
		var out := Vector3(cos(a), 0, sin(a))
		rod([AT + out * 0.138, AT + out * 0.146 + Vector3(0, 0.15, 0), AT + out * 0.138 + Vector3(0, 0.3, 0)], [0.034, 0.036, 0.034], "b07a44" if k % 2 else "c98f55", 0.05, 8)
	for y: float in [0.05, 0.25]:
		ring(AT + Vector3(0, y, 0), 0.176, 0.011, "8a949c", 0.5)
		ring(AT + Vector3(0, y + 0.018, 0), 0.176, 0.011, "8a949c", 0.5)
	rod([AT + Vector3(-0.15, 0.27, 0), AT + Vector3(-0.29, 0.26, 0), AT + Vector3(-0.29, 0.09, 0), AT + Vector3(-0.16, 0.06, 0)], [0.024, 0.026, 0.024], "9a6a38", 0.05)
	for k in 26:
		var at := strewn(k, 26, 0.15)
		ball(AT + at + Vector3(0, 0.31 + 0.025 * (1.0 - at.length() / 0.15), 0), 0.046, "fffaf0", Vector3.ONE, 0.1)
	for k in 3:
		ball(AT + Vector3(0.05 + 0.03 * k, 0.28 - 0.035 * k, 0.16), 0.032 - 0.005 * k, "fffaf0", Vector3.ONE, 0.1)
	beside("honey", Vector3(0.23, 0, 0.08), 1.3)


func _straw(at: Vector3, col: String) -> void:
	rod([at, at + Vector3(0.05, 0.3, 0), at + Vector3(0.06, 0.36, 0), at + Vector3(0.13, 0.4, 0)], [0.012, 0.012], col, 0.2, 10)


func strawberry_cranberry_juice() -> void:   # a tall straight glass
	turned([[0, 0], [0.085, 0], [0.09, 0.01], [0.11, 0.36], [0.105, 0.36], [0.098, 0.3]], "eaf5f7", AT, 0.8, false)
	turned([[0.0915, 0.012], [0.1095, 0.32], [0, 0.32]], "d8203c", AT, 0.7, false)
	_straw(AT + Vector3(-0.02, 0.12, 0), "fffaf0")
	for k in 3:
		box(AT + Vector3(-0.06 + 0.035 * k, 0.3, -0.03 + 0.02 * k), AT + Vector3(-0.015 + 0.035 * k, 0.345, 0.015 + 0.02 * k), "ffd9de", 0.01, 0.8)
	strawberry(AT + Vector3(0.1, 0.36, 0.04), 0.9, Vector3(0.2, 0, -0.35))
	beside("cranberries", Vector3(0.18, 0, 0.16), 0.95)
	beside("strawberries", Vector3(0.3, 0, 0.0), 0.85)


func sunrise_punch() -> void:   # a curved glass, its colour rising from red to gold
	glass(AT, [[0, 0], [0.07, 0], [0.072, 0.008], [0.025, 0.035], [0.06, 0.08], [0.095, 0.17], [0.075, 0.26], [0.105, 0.38], [0.1, 0.38]], 0.045, 0.345,
		["e02a3c", "f2482a", "ff6a24", "ff8a1f", "ffa62a", "ffbf34", "ffd23f"])
	_straw(AT + Vector3(-0.03, 0.15, 0), "e02a3c")
	slice(AT + Vector3(0.105, 0.38, 0.03), 0.07, "ff9a1f", "ffb648", Vector3(PI / 2, 0.2, 0))
	beside("oranges", Vector3(0.24, 0, 0.06), 1.0)


func spicy_tomato_juice() -> void:   # salted rim, a stick of green, a chili
	turned([[0, 0], [0.12, 0], [0.125, 0.012], [0.125, 0.27], [0.119, 0.27], [0.118, 0.2]], "eaf5f7", AT, 0.8, false)
	turned([[0.1265, 0.014], [0.1265, 0.235], [0, 0.235]], "e0381f", AT, 0.6, false)
	for k in 26:
		ball(AT + Vector3(cos(TAU * k / 26) * 0.122, 0.272, sin(TAU * k / 26) * 0.122), 0.012, "fffdf6", Vector3.ONE, 0.1)
	rod([AT + Vector3(-0.04, 0.1, 0.0), AT + Vector3(-0.06, 0.42, 0)], [0.024, 0.02], "8fc45a", 0.1, 12)
	for k in 5:
		leaf(AT + Vector3(-0.06, 0.41, 0), 0.1, TAU * k / 5, "5aa13a", 0.8)
	group(AT + Vector3(0.12, 0.29, 0.03), Vector3(0, -0.3, -1.1), 1.0, func() -> void: chili(Vector3.ZERO, 0.0))
	beside("tomatoes", Vector3(0.24, 0, 0.1), 1.05)


func watermelon_cooler() -> void:   # served in the melon
	turned([[0, 0], [0.09, 0.005], [0.19, 0.09], [0.215, 0.2], [0.2, 0.28], [0.18, 0.28]], "3f8f3a", AT, 0.3)
	for k in 12:
		var a := TAU * k / 12
		var out := Vector3(cos(a), 0, sin(a))
		rod([AT + out * 0.1 + Vector3(0, 0.008, 0), AT + out * 0.191 + Vector3(0, 0.09, 0), AT + out * 0.2165 + Vector3(0, 0.2, 0), AT + out * 0.202 + Vector3(0, 0.275, 0)], [0.004, 0.014, 0.012, 0.008], "24632a", 0.2, 8)
	turned([[0.203, 0.278], [0.19, 0.288], [0.165, 0.28]], "dff0b0", AT, 0.1, false)
	turned([[0.17, 0.272], [0, 0.272]], "ff5c5c", AT, 0.7, false)
	for k in 6:
		ball(AT + strewn(k, 6, 0.13) + Vector3(0, 0.28, 0), 0.034, "ef4b4b" if k % 2 else "ffd0d0", Vector3.ONE, 0.3)
	_straw(AT + Vector3(-0.02, 0.14, 0.02), "fffaf0")
	slice(AT + Vector3(0.18, 0.31, 0.06), 0.06, "ffd21f", "fff6b8", Vector3(PI / 2, 0.3, 0))
	beside("watermelon", Vector3(0.27, 0, 0.1), 0.95)


func tropical_punch() -> void:   # served in a pineapple
	turned([[0, 0], [0.11, 0.01], [0.165, 0.11], [0.165, 0.2], [0.14, 0.28], [0.125, 0.28]], "e9a72a", AT, 0.1)
	for k in 84:
		var y := 0.02 + 0.25 * (k / 83.0)
		var r := 0.168 * pow(sin(PI * clampf(y / 0.28 * 0.62 + 0.2, 0, 1)), 0.55)
		ball(AT + Vector3(cos(k * GOLDEN) * r, y, sin(k * GOLDEN) * r), 0.021, "f7c64c" if k % 2 else "c98420", Vector3.ONE, 0)
	turned([[0.13, 0.27], [0, 0.272]], "ffe07a", AT, 0.7, false)
	_straw(AT + Vector3(-0.04, 0.14, 0), "ef5f9a")
	group(AT + Vector3(0.05, 0.42, 0.0), Vector3(0, 0, -0.25), 1.0, func() -> void:   # (a paper umbrella)
		turned([[0.13, 0.0], [0.07, 0.045], [0, 0.07]], "ef5f9a", Vector3.ZERO, 0.0)
		for k in 8:
			rod([Vector3(0, 0.072, 0), Vector3(cos(TAU * k / 8) * 0.072, 0.047, sin(TAU * k / 8) * 0.072), Vector3(cos(TAU * k / 8) * 0.13, 0.002, sin(TAU * k / 8) * 0.13)], [0.005, 0.005], "ffe07a", 0, 6)
		rod([Vector3(0, 0.08, 0), Vector3(0, -0.17, 0)], [0.006, 0.006], "c98f55", 0, 6))
	beside("pineapples", Vector3(0.24, 0, 0.02), 1.0)


func melon_juice() -> void:   # a handled jar with a screw lid
	turned([[0, 0], [0.12, 0], [0.13, 0.015], [0.13, 0.24], [0.11, 0.28], [0.1, 0.285], [0.1, 0.3]], "eaf5f0", AT, 0.8)
	turned([[0.1315, 0.018], [0.1315, 0.235], [0.118, 0.265]], "ffb25a", AT, 0.7)
	drum(AT + Vector3(0, 0.285, 0), 0.112, 0.045, "d9a93c", 0.6)
	rod([AT + Vector3(-0.12, 0.22, 0), AT + Vector3(-0.21, 0.21, 0), AT + Vector3(-0.21, 0.09, 0), AT + Vector3(-0.125, 0.07, 0)], [0.018, 0.018], "eaf5f0", 0.7)
	rod([AT + Vector3(0.03, 0.31, 0), AT + Vector3(0.06, 0.48, 0)], [0.013, 0.013], "5aa13a", 0.2)
	for k in 5:
		ball(AT + Vector3(-0.06 + 0.03 * k, 0.07 + 0.035 * (k % 3), 0.126 - 0.01 * absf(k - 2.0)), 0.028, "f6d04a" if k % 2 else "ef4b4b", Vector3(1, 1, 0.5), 0.3)
	beside("yellow_melon", Vector3(0.22, 0, 0.0), 1.1)
	beside("watermelon", Vector3(0.28, 0, 0.19), 0.6)


func petals(col: String, n := 9) -> void:   # a few fallen about
	for k in n:
		var at := strewn(k, n, 0.3) + Vector3(0.04, 0.006, 0.12)
		if at.z > 0.1:
			ball(at, 0.026, col, Vector3(1.1, 0.2, 0.75), 0.05).rotation.y = k


func rose_petal_water() -> void:   # a pitcher of petals
	glass(AT, [[0, 0], [0.1, 0], [0.13, 0.03], [0.14, 0.11], [0.1, 0.22], [0.085, 0.28], [0.105, 0.33], [0.1, 0.33]], 0.012, 0.23, ["f7a8c4"])
	for k in 12:
		var a := k * GOLDEN
		ball(AT + Vector3(cos(a) * 0.13, 0.05 + 0.011 * k, sin(a) * 0.13), 0.024, "ef7fa6", Vector3(1, 0.8, 0.6), 0.1)
	rod([AT + Vector3(-0.09, 0.29, 0), AT + Vector3(-0.19, 0.26, 0), AT + Vector3(-0.19, 0.14, 0), AT + Vector3(-0.13, 0.08, 0)], [0.014, 0.016, 0.014], "d3ecf3", 0.7)
	petals("ffa9c4")
	beside("pink_roses", Vector3(0.22, 0, 0.08), 1.05)
