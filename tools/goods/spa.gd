# gdlint: disable=max-line-length
extends "res://tools/goods/produce.gd"
## The Spa's goods: no two bottles, soaps, candles or sachets of one shape.

const AT := Vector3(-0.12, 0, 0)
const GOLD := "e0b04a"


func petals(col: String, n := 9) -> void:   # a few fallen about
	for k in n:
		var at := strewn(k, n, 0.3) + Vector3(0.04, 0.006, 0.12)
		if at.z > 0.1:
			ball(at, 0.026, col, Vector3(1.1, 0.2, 0.75), 0.05).rotation.y = k


func rose_water() -> void:   # a round flask with a puffer
	turned([[0, 0], [0.07, 0], [0.085, 0.012], [0.16, 0.09], [0.16, 0.17], [0.08, 0.25], [0.04, 0.27], [0.04, 0.3], [0, 0.3]], "f59ab4", AT, 0.8)
	turned([[0.045, 0.285], [0.05, 0.29], [0.05, 0.33], [0.03, 0.345], [0.02, 0.38], [0, 0.382]], GOLD, AT, 0.6, false)
	rod([AT + Vector3(0.0, 0.345, 0), AT + Vector3(-0.1, 0.36, 0.03), AT + Vector3(-0.19, 0.3, 0.06)], [0.012, 0.01, 0.014], GOLD, 0.5)
	ball(AT + Vector3(-0.2, 0.25, 0.07), 0.058, "c8203c", Vector3(0.95, 1.15, 0.95), 0.25)
	for k in 9:
		rod([AT + Vector3(-0.235 + 0.009 * k, 0.19, 0.07), AT + Vector3(-0.24 + 0.01 * k, 0.12 + 0.008 * (k % 2), 0.07)], [0.003, 0.003], GOLD, 0.2, 6)
	_rose(AT + Vector3(0, 0.13, 0.155), 0.75, "c8203c", "e0465c")
	beside("cut_roses", Vector3(0.22, 0, 0.1), 1.05)


func iris_perfume() -> void:   # a tall cut crystal
	var outline := [Vector2(-0.085, 0), Vector2(0.085, 0), Vector2(0.125, 0.1), Vector2(0.125, 0.22), Vector2(0.06, 0.33), Vector2(-0.06, 0.33), Vector2(-0.125, 0.22), Vector2(-0.125, 0.1)]
	group(AT, Vector3(0, 0.25, 0), 1.0, func() -> void:
		slab(outline, 0.07, "a78bf0", 0.03, 0.8)
		drum(Vector3(0, 0.325, 0), 0.035, 0.045, GOLD, 0.6)
		ModelKit.facet_ball(root, Vector3(0, 0.43, 0), 0.075, paint("c9b6ff", 0.9), Vector3(1, 1.1, 1))
		ball(Vector3(0, 0.17, 0.072), 0.045, "ffe9a0", Vector3(1, 1, 0.2), 0.4))
	beside("iris", Vector3(0.22, 0, 0.1), 1.1)


func floral_perfume() -> void:   # a flat round like a coin, a flower for a stopper
	group(AT + Vector3(0, 0.16, 0), Vector3(PI / 2, 0, 0.2), 1.0, func() -> void:
		turned([[0, -0.05], [0.13, -0.05], [0.155, -0.02], [0.155, 0.02], [0.13, 0.05], [0, 0.05]], "7fa0f5", Vector3.ZERO, 0.8, false)
		turned([[0.1, 0.0505], [0.09, 0.056], [0, 0.056]], "cfdcff", Vector3.ZERO, 0.5, false))
	box(AT + Vector3(-0.07, 0, -0.045), AT + Vector3(0.07, 0.025, 0.045), GOLD, 0.008, 0.6)
	drum(AT + Vector3(0, 0.305, 0), 0.034, 0.04, GOLD, 0.6)
	bloom(AT + Vector3(0, 0.4, 0.0), 6, 0.075, 0.055, "4f6fe0", "fff6d0", 0.025, 1.1)
	beside("blueberries", Vector3(0.23, 0, 0.1), 1.05)


func devotion_perfume() -> void:   # a heart
	group(AT, Vector3(0, 0.2, 0), 1.0, func() -> void:
		var heart := []
		for k in 32:
			var t := TAU * k / 32
			heart.append(Vector2(0.0098 * 16.0 * pow(sin(t), 3.0), 0.165 + 0.0098 * (13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))))
		heart.reverse()
		slab(heart, 0.055, "e85c8e", 0.03, 0.8)
		box(Vector3(-0.055, 0, -0.045), Vector3(0.055, 0.03, 0.045), GOLD, 0.01, 0.6)
		drum(Vector3(0, 0.235, 0), 0.03, 0.06, GOLD, 0.6)
		ball(Vector3(0, 0.335, 0), 0.05, "ffd0e0", Vector3.ONE, 0.8))
	beside("lilac", Vector3(0.22, 0, 0.08), 1.15)


func farmers_frenzy_perfume() -> void:   # a squat jug of scent in a straw hat
	turned([[0, 0], [0.11, 0], [0.13, 0.02], [0.13, 0.2], [0.1, 0.24], [0.05, 0.26], [0.05, 0.28], [0, 0.28]], "c99be0", AT, 0.8)
	label(AT, 0.1315, 0.1315, 0.05, 0.17, 0.9, "fbf0d6")
	for k in 3:
		ear(AT + Vector3(-0.015 + 0.015 * k, 0.065, 0.135), AT + Vector3(-0.03 + 0.03 * k, 0.11, 0.138))
	turned([[0.19, 0.262], [0.18, 0.256], [0.08, 0.275], [0.075, 0.34], [0.055, 0.362], [0, 0.365]], "e9c764", AT, 0.0)
	ring(AT + Vector3(0, 0.29, 0), 0.08, 0.012, "c0392b")
	beside("lavender", Vector3(0.22, 0, 0.1), 1.2)


# ---------------------------------------------------------------- sachets


func _tied_bag(at: Vector3, s: float, cloth: String, tie: String) -> void:
	group(at, Vector3.ZERO, s, func() -> void:
		turned([[0, 0], [0.1, 0], [0.165, 0.06], [0.165, 0.14], [0.1, 0.22], [0.045, 0.25], [0.06, 0.28], [0.1, 0.32], [0.09, 0.32], [0.04, 0.27]], cloth, Vector3.ZERO, 0.0)
		for k in 10:
			var a := TAU * k / 10
			rod([Vector3(cos(a) * 0.045, 0.255, sin(a) * 0.045), Vector3(cos(a) * 0.1, 0.225, sin(a) * 0.1), Vector3(cos(a) * 0.15, 0.17, sin(a) * 0.15)], [0.007, 0.008, 0.001], Color(cloth).darkened(0.12).to_html(false), 0, 6)
		ring(Vector3(0, 0.25, 0), 0.05, 0.012, tie)
		bow(Vector3(0, 0.25, 0.06), 0.085, tie))


func fresh_sachet() -> void:   # a round bag, tied
	_tied_bag(AT, 1.1, "f7b9a4", "c0392b")
	bloom(AT + Vector3(0, 0.11, 0.18), 7, 0.045, 0.034, "c0392b", "ffd84a", 0.018, 1.45)
	beside("cranberries", Vector3(0.22, 0, 0.12), 1.1)


func tulip_sachet() -> void:   # a square cushion with a stitched edge, a loop to hang it
	group(AT + Vector3(0, 0.17, 0), Vector3(-0.2, 0.15, 0.1), 1.0, func() -> void:
		box(Vector3(-0.155, -0.155, -0.06), Vector3(0.155, 0.155, 0.06), "ffd9a8", 0.05)
		var sides := [Vector2(-0.18, -0.18), Vector2(0.18, -0.18), Vector2(0.18, 0.18), Vector2(-0.18, 0.18)]
		slab(sides, 0.014, "ffe6c4", 0.012)
		for k in 4:
			for j in 7:
				var p := (sides[k] as Vector2).lerp(sides[(k + 1) % 4], (j + 0.5) / 7.0) * 0.94
				ball(Vector3(p.x, p.y, 0.014), 0.011, "f58a1f", Vector3(1, 1, 0.5), 0)
		rod([Vector3(-0.02, 0.18, 0), Vector3(-0.06, 0.28, 0), Vector3(0.0, 0.32, 0), Vector3(0.06, 0.28, 0), Vector3(0.02, 0.18, 0)], [0.007, 0.007], "f58a1f", 0, 8)
		for j in 3:
			ball(Vector3(-0.03 + 0.03 * j, 0.035, 0.064), 0.03, "f58a1f" if j % 2 else "ffae42", Vector3(0.75, 1.5, 0.35), 0.1)
		rod([Vector3(0, 0, 0.064), Vector3(0.005, -0.09, 0.063)], [0.008, 0.007], "5f9f3c", 0, 8)
		ball(Vector3(0.03, -0.05, 0.062), 0.035, "5f9f3c", Vector3(0.45, 1, 0.3), 0).rotation.z = -0.5)
	beside("cut_tulips", Vector3(0.22, 0, 0.1), 1.1)


func petal_sachet() -> void:   # a paper cone, petals heaped in it
	group(AT + Vector3(0, 0.005, 0), Vector3(0, 0, -0.12), 1.0, func() -> void:
		turned([[0.0, 0], [0.03, 0.03], [0.15, 0.27], [0.146, 0.27], [0.12, 0.23]], "efe3ff", Vector3.ZERO, 0.0, false)
		for k in 5:
			ring(Vector3(0, 0.06 + 0.045 * k, 0), 0.043 + 0.0225 * k, 0.005, "8a6ae0")
		for k in 36:
			var at := strewn(k, 36, 0.135)
			ball(at + Vector3(0, 0.275 + 0.05 * (1.0 - at.length() / 0.135), 0), 0.03, ["8a6ae0", "6a4bc8", "c9b6ff"][k % 3], Vector3(1.1, 0.45, 0.8), 0.05).rotation = Vector3(k, k * 1.3, 0)
		bow(Vector3(0, 0.115, 0.085), 0.08, "ffd23f"))
	petals("8a6ae0")
	beside("iris", Vector3(0.23, 0, 0.08), 1.1)


func pick_me_up_sachet() -> void:   # a burlap pouch spilling coffee
	turned([[0, 0], [0.13, 0], [0.18, 0.05], [0.175, 0.15], [0.14, 0.22], [0.155, 0.255], [0.15, 0.255], [0.13, 0.22]], "c9a468", AT, 0.0)
	ring(AT + Vector3(0, 0.215, 0), 0.143, 0.009, "5a9a3c")
	for k in 30:
		var at := strewn(k, 30, 0.125)
		group(AT + at + Vector3(0, 0.245 + 0.035 * (1.0 - at.length() / 0.125), 0), Vector3(0.4, k, 0), 0.8, func() -> void:
			ball(Vector3.ZERO, 0.036, "5d351c", Vector3(1.3, 0.72, 0.95), 0.25))
	label(AT, 0.186, 0.181, 0.06, 0.15, 0.4, "f6ead0")
	leaf(AT + Vector3(-0.01, 0.085, 0.187), 0.05, PI / 2, "4c9c3a", 0.0)
	leaf(AT + Vector3(0.01, 0.115, 0.186), 0.05, -PI / 2, "4c9c3a", 0.0)
	beside("coffee", Vector3(0.24, 0, 0.13), 1.0)


# ---------------------------------------------------------------- soaps


func _bar(at: Vector3, half: Vector3, col: String, turn := 0.0, bevel := 0.03) -> Node3D:
	return group(at, Vector3(0, turn, 0), 1.0, func() -> void:
		box(Vector3(-half.x, 0, -half.z), Vector3(half.x, half.y * 2, half.z), col, bevel, 0.3))


func _suds(at: Vector3, n: int) -> void:
	for k in n:
		ball(at + strewn(k, n, 0.09) * Vector3(1, 0, 0.8) + Vector3(0, 0.02 + 0.016 * (k % 3), 0), 0.02 + 0.011 * (k % 4), "f4fbff", Vector3.ONE, 0.7)


func goat_milk_soap() -> void:   # three plain blocks tied with twine
	for k in 3:
		_bar(AT + Vector3(0.01 * (k - 1), 0.088 * k, 0), Vector3(0.17, 0.043, 0.11), ["fbf3e2", "f6e6c6", "fffaf0"][k], 0.06 * (k - 1), 0.014)
	for z: float in [0.0]:
		rod([AT + Vector3(0.02, 0, 0.118), AT + Vector3(0.02, 0.14, 0.121), AT + Vector3(0.02, 0.268, 0.11), AT + Vector3(0.02, 0.27, -0.1)], [0.006, 0.006], "b98b5a", 0, 8)
	rod([AT + Vector3(-0.182, 0.13, 0.05), AT + Vector3(-0.1, 0.13, 0.12), AT + Vector3(0.1, 0.13, 0.122), AT + Vector3(0.18, 0.13, 0.05)], [0.006, 0.006], "b98b5a", 0, 8)
	leaf(AT + Vector3(0.02, 0.275, 0.0), 0.13, 1.1, "7fb06a", 0.1)
	leaf(AT + Vector3(0.02, 0.275, 0.0), 0.12, 2.3, "93c07c", 0.1)
	beside("goat_milk", Vector3(0.2, 0, -0.02), 1.2)
	beside("honey", Vector3(0.3, 0, 0.17), 0.75)


func lily_soap() -> void:   # a pink oval in a shell dish
	for k in 11:
		var a := PI * k / 10.0
		rod([AT + Vector3(0, 0.02, 0.05), AT + Vector3(cos(a) * 0.14, 0.03, 0.05 - sin(a) * 0.13), AT + Vector3(cos(a) * 0.23, 0.1, 0.05 - sin(a) * 0.19)], [0.03, 0.036, 0.03], "fff3e6" if k % 2 else "f6dcc8", 0.3, 10)
	ball(AT + Vector3(0, 0.03, 0.06), 0.2, "fff3e6", Vector3(1, 0.14, 0.62), 0.3)
	ball(AT + Vector3(0, 0.1, 0.05), 0.155, "ffaecb", Vector3(1, 0.42, 0.68), 0.35)
	bloom(AT + Vector3(0, 0.155, 0.075), 6, 0.05, 0.022, "ffd9e6", "ffe9a0", 0.01, 0.6)
	_suds(AT + Vector3(-0.15, 0.07, 0.1), 7)
	beside("cut_lilies", Vector3(0.24, 0, 0.1), 1.15)


func lily_of_the_valley_soap() -> void:   # a round blue cake, stamped, on a slatted tray
	for k in 5:
		box(AT + Vector3(-0.2 + 0.085 * k, 0.03, -0.14), AT + Vector3(-0.14 + 0.085 * k, 0.05, 0.16), "c98f55", 0.006)
	for z: float in [-0.1, 0.11]:
		box(AT + Vector3(-0.21, 0, z), AT + Vector3(0.21, 0.03, z + 0.03), "b07a44", 0.006)
	group(AT + Vector3(0, 0.05, 0.01), Vector3(0.0, 0, 0), 1.0, func() -> void:
		turned([[0, 0], [0.12, 0], [0.15, 0.03], [0.15, 0.07], [0.12, 0.1], [0, 0.1]], "8fb6f5", Vector3.ZERO, 0.35)
		ring(Vector3(0, 0.1, 0), 0.1, 0.006, "c4d8ff", 0.3))
	group(AT + Vector3(0, 0.3, -0.02), Vector3(PI / 2 - 0.15, 0, 0), 1.0, func() -> void:
		turned([[0, -0.045], [0.11, -0.045], [0.14, -0.015], [0.14, 0.015], [0.11, 0.045], [0, 0.045]], "a5c6fb", Vector3.ZERO, 0.35)
		ring(Vector3(0, 0.045, 0), 0.095, 0.006, "d9e7ff", 0.3))
	for k in 5:
		ball(AT + Vector3(-0.05 + 0.022 * k, 0.33 - 0.018 * absf(k - 1.0), 0.04), 0.014, "fffdf6", Vector3.ONE, 0.2)
	rod([AT + Vector3(-0.07, 0.25, 0.035), AT + Vector3(-0.03, 0.34, 0.035), AT + Vector3(0.06, 0.34, 0.035)], [0.005, 0.005], "5f9f3c", 0, 6)
	_suds(AT + Vector3(0.14, 0.06, 0.12), 7)
	beside("lilies", Vector3(0.25, 0, 0.1), 1.1)


func iris_soap() -> void:   # thick slices off a swirled log
	for k in 3:
		group(AT + Vector3(-0.1 + 0.11 * k, 0, -0.06 + 0.06 * k), Vector3(0, 0.25, 0), 1.0, func() -> void:
			box(Vector3(-0.13, 0, -0.028), Vector3(0.13, 0.22, 0.028), "b9a0f5", 0.014, 0.3)
			for j in 3:
				rod([Vector3(-0.11, 0.05 + 0.06 * j, 0.028), Vector3(-0.04, 0.085 + 0.06 * j, 0.0285), Vector3(0.03, 0.035 + 0.06 * j, 0.0285), Vector3(0.11, 0.07 + 0.06 * j, 0.028)], [0.005, 0.014, 0.016, 0.005], ["6a4bc8", "f0e8ff", "8a6ae0"][j], 0.2, 8))
	_suds(AT + Vector3(0.02, 0, 0.2), 8)
	beside("iris", Vector3(0.26, 0, 0.08), 1.1)


func royal_bath_set() -> void:   # a gold-rimmed basket: soap, sponge, bottle, brush
	turned([[0, 0], [0.17, 0], [0.215, 0.12], [0.205, 0.12], [0.17, 0.03]], "8a62c9", AT, 0.2, false)
	for k in 4:
		ring(AT + Vector3(0, 0.02 + 0.027 * k, 0), 0.177 + 0.0098 * k, 0.012, "a57ee0" if k % 2 else "7a52b8", 0.1)
	ring(AT + Vector3(0, 0.122, 0), 0.214, 0.014, GOLD, 0.6)
	rod([AT + Vector3(-0.21, 0.12, 0), AT + Vector3(-0.16, 0.38, 0), AT + Vector3(0, 0.46, 0), AT + Vector3(0.16, 0.38, 0), AT + Vector3(0.21, 0.12, 0)], [0.012, 0.012], GOLD, 0.6)
	turned([[0, 0.05], [0.06, 0.05], [0.06, 0.24], [0.025, 0.28], [0.025, 0.31], [0, 0.31]], "c9b6ff", AT + Vector3(-0.09, 0, -0.03), 0.8)
	ball(AT + Vector3(-0.09, 0.33, -0.03), 0.032, GOLD, Vector3.ONE, 0.6)
	ball(AT + Vector3(0.05, 0.19, -0.03), 0.095, "ffe08a", Vector3(1, 0.85, 0.9), 0.0)
	for k in 16:
		ball(AT + Vector3(0.05, 0.19, -0.03) + spread(k, 16) * Vector3(0.094, 0.08, 0.085), 0.012, "d9a93c", Vector3.ONE, 0)
	ball(AT + Vector3(-0.02, 0.15, 0.1), 0.085, "fff3e6", Vector3(1.1, 0.5, 0.7), 0.3)
	ball(AT + Vector3(0.12, 0.15, 0.08), 0.07, "ffaecb", Vector3(1.1, 0.5, 0.7), 0.3)
	bow(AT + Vector3(0, 0.1, 0.225), 0.09, GOLD)
	beside("cut_irises", Vector3(0.26, 0, 0.1), 1.05)


# ---------------------------------------------------------------- lotions and oils


func citrus_bath_oil() -> void:   # slices of orange in a clear corked bottle
	turned([[0, 0], [0.115, 0], [0.125, 0.012], [0.125, 0.26], [0.09, 0.31], [0.045, 0.335], [0.045, 0.39], [0.055, 0.4], [0, 0.4]], "ffcf5c", AT, 0.8)
	for k in 5:
		var a := -1.1 + 0.55 * k
		group(AT + Vector3(sin(a) * 0.124, 0.06 + 0.045 * k, cos(a) * 0.124), Vector3(PI / 2, 0, 0) + Vector3(0, a, 0), 1.0, func() -> void:
			slice(Vector3.ZERO, 0.052, "ff9a1f" if k % 2 else "ffdd2e", "ffb648" if k % 2 else "fff2a0"))
	drum(AT + Vector3(0, 0.39, 0), 0.042, 0.07, "c89a63", 0.0, 0.046)
	twine(AT + Vector3(0, 0.345, 0), 0.05)
	beside("oranges", Vector3(0.23, 0, 0.07), 1.0)


func _pump(at: Vector3, col: String, high: float) -> void:
	drum(at, 0.045, 0.04, col, 0.5)
	drum(at + Vector3(0, 0.035, 0), 0.016, high, "e9eef2", 0.6)
	box(at + Vector3(-0.03, 0.03 + high, -0.026), at + Vector3(0.035, 0.065 + high, 0.026), col, 0.012, 0.5)
	rod([at + Vector3(0.02, 0.048 + high, 0), at + Vector3(0.1, 0.05 + high, 0), at + Vector3(0.118, 0.03 + high, 0)], [0.014, 0.013, 0.011], col, 0.5)


func daisy_lotion() -> void:   # a white pump bottle with a big daisy
	turned([[0, 0], [0.12, 0], [0.13, 0.015], [0.13, 0.24], [0.11, 0.28], [0.05, 0.3], [0, 0.3]], "fffaf0", AT, 0.5)
	_pump(AT + Vector3(0, 0.295, 0), "8fc46a", 0.05)
	bloom(AT + Vector3(0, 0.15, 0.13), 12, 0.065, 0.026, "ffffff", "ffc527", 0.026, 1.5)
	turned([[0.131, 0.02], [0.1315, 0.05]], "8fc46a", AT, 0.3, false)
	ring(AT + Vector3(0, 0.24, 0), 0.13, 0.006, "8fc46a")
	beside("cut_daisies", Vector3(0.22, 0, 0.1), 1.2)


func sunflower_oil_rub() -> void:   # a low wide amber jar, its lid beside it
	turned([[0, 0], [0.16, 0], [0.175, 0.02], [0.175, 0.14], [0.16, 0.16], [0.155, 0.16]], "d98a1f", AT, 0.8, false)
	turned([[0.155, 0.15], [0.1, 0.165], [0, 0.17]], "ffe08a", AT, 0.5)
	ball(AT + Vector3(0.02, 0.17, 0.02), 0.07, "ffeaa8", Vector3(1.2, 0.35, 0.9), 0.5)
	label(AT, 0.1765, 0.1765, 0.03, 0.125, 0.8, "fff6e0")
	bloom(AT + Vector3(0, 0.078, 0.177), 12, 0.026, 0.014, "ffb216", "5c3a1e", 0.016, 1.5)
	group(AT + Vector3(-0.15, 0.13, -0.16), Vector3(1.2, 0.4, 0), 1.0, func() -> void:
		drum(Vector3.ZERO, 0.17, 0.04, "c89a63", 0.05))
	beside("sunflowers", Vector3(0.24, 0, 0.1), 0.95)


func soothing_herbal_lotion() -> void:   # a tube standing on its cap
	group(AT, Vector3(0, 0.25, 0), 1.0, func() -> void:
		drum(Vector3.ZERO, 0.075, 0.07, "fffaf0", 0.4)
		for k in 40:
			var t := k / 39.0
			ball(Vector3(0, 0.08 + 0.3 * t, 0), 0.1, "a9dcb0", Vector3(1.0 + 0.32 * t, 0.45, lerpf(1.0, 0.1, t)), 0.35)
		box(Vector3(-0.135, 0.37, -0.008), Vector3(0.135, 0.42, 0.008), "7fc08c", 0.004, 0.2)
		for k in 8:
			rod([Vector3(-0.12 + 0.034 * k, 0.375, 0.009), Vector3(-0.12 + 0.034 * k, 0.415, 0.009)], [0.003, 0.003], "5fa070", 0, 6)
		leaf(Vector3(0.0, 0.16, 0.085), 0.1, PI / 2, "3f8a4a", 0.5)
		leaf(Vector3(0.0, 0.16, 0.085), 0.1, -PI / 2, "3f8a4a", 0.5)
		leaf(Vector3(0.0, 0.17, 0.09), 0.11, 0.0, "56a35c", 1.45))
	beside("aloe_vera", Vector3(0.23, 0, 0.05), 1.15)


func relaxation_oil() -> void:   # a small dark bottle with a dropper
	turned([[0, 0], [0.125, 0], [0.135, 0.015], [0.135, 0.17], [0.11, 0.22], [0.05, 0.245], [0.05, 0.275], [0, 0.275]], "3c2a66", AT, 0.8)
	drum(AT + Vector3(0, 0.27, 0), 0.06, 0.055, "e9eef2", 0.5)
	turned([[0, 0], [0.034, 0], [0.04, 0.05], [0.034, 0.1], [0.0, 0.118]], "2b2b33", AT + Vector3(0, 0.322, 0), 0.3)
	label(AT, 0.1365, 0.1365, 0.045, 0.15, 1.1, "e9dcf7")
	ball(AT + Vector3(-0.006, 0.1, 0.137), 0.034, "8a62c9", Vector3(1, 1, 0.2), 0.1)
	ball(AT + Vector3(0.012, 0.108, 0.14), 0.029, "e9dcf7", Vector3(1, 1, 0.2), 0.1)
	beside("blackberries", Vector3(0.23, 0, 0.1), 1.05)


func energizing_lotion() -> void:   # a tall green flask with a sprayer, a sun on it
	turned([[0, 0], [0.09, 0], [0.1, 0.012], [0.075, 0.12], [0.095, 0.25], [0.085, 0.29], [0.045, 0.31], [0, 0.31]], "8fd65a", AT, 0.7)
	drum(AT + Vector3(0, 0.305, 0), 0.05, 0.045, "ff8a3c", 0.4)
	box(AT + Vector3(-0.045, 0.345, -0.03), AT + Vector3(0.075, 0.395, 0.03), "ff8a3c", 0.014, 0.4)
	drum(AT + Vector3(0.0, 0.345, 0), 0.02, 0.01, "fffaf0")
	rod([AT + Vector3(0.05, 0.35, 0), AT + Vector3(0.075, 0.31, 0), AT + Vector3(0.065, 0.275, 0)], [0.012, 0.01, 0.007], "fffaf0", 0.3)
	bloom(AT + Vector3(0, 0.215, 0.092), 9, 0.03, 0.016, "ffd23f", "ff8a3c", 0.022, 1.45)
	beside("red_tulips", Vector3(0.18, 0, 0.0), 1.1)
	beside("aloe_vera", Vector3(0.32, 0, 0.16), 0.75)


func daffodil_lotion() -> void:   # an open cream jar of white glass
	turned([[0, 0], [0.12, 0], [0.16, 0.05], [0.16, 0.12], [0.135, 0.155], [0.13, 0.155]], "fffdf6", AT, 0.6)
	turned([[0.135, 0.145], [0.09, 0.17], [0.05, 0.19], [0.02, 0.235], [0, 0.24]], "ffe66a", AT, 0.3)
	ring(AT + Vector3(0, 0.152, 0), 0.136, 0.009, GOLD, 0.6)
	bloom(AT + Vector3(0, 0.08, 0.162), 6, 0.034, 0.024, "ffe04a", "ff9f1c", 0.014, 1.4)
	group(AT + Vector3(-0.15, 0.125, -0.14), Vector3(1.15, 0.5, 0), 1.0, func() -> void:
		drum(Vector3.ZERO, 0.15, 0.035, GOLD, 0.6)
		ball(Vector3(0, 0.05, 0), 0.03, GOLD, Vector3.ONE, 0.6))
	beside("daffodils", Vector3(0.23, 0, 0.1), 1.2)


# ---------------------------------------------------------------- candles


func flame(at: Vector3, s := 1.0) -> void:
	rod([at + Vector3(0, -0.02, 0), at + Vector3(0.003, 0.016, 0) * s], [0.005, 0.004], "3a2f28", 0, 6)
	turned([[0, 0.008], [0.019, 0.03], [0.022, 0.05], [0.012, 0.085], [0, 0.118]].map(func(p: Array) -> Array: return [p[0] * s, p[1] * s]), "ffae2e", at, 0.0)
	turned([[0, 0.014], [0.011, 0.03], [0.012, 0.045], [0, 0.074]].map(func(p: Array) -> Array: return [p[0] * s, p[1] * s]), "fff6c0", at + Vector3(0, 0, 0.0125 * s), 0.0)


func honey_candle() -> void:   # rolled from sheets of comb
	for p: Array in [[-0.07, 0.3, 0.085, -0.03], [0.1, 0.2, 0.075, 0.05]]:
		var at := AT + Vector3(p[0], 0, p[3])
		drum(at, p[2], p[1], "f0a92a", 0.1)
		for row in int(p[1] / 0.034):
			for k in 15:
				var a := TAU * (k + 0.5 * (row % 2)) / 15
				ball(at + Vector3(cos(a) * p[2], 0.02 + 0.034 * row, sin(a) * p[2]), 0.0135, "ffc64a", Vector3.ONE, 0.2)
		ring(at + Vector3(0, p[1], 0), p[2] * 0.6, 0.008, "d98a1f")
		flame(at + Vector3(0, p[1] + 0.01, 0))
	beside("honey", Vector3(0.24, 0, 0.08), 1.25)


func meadow_candle() -> void:   # in a glass, flowers pressed round it
	turned([[0, 0], [0.13, 0], [0.145, 0.02], [0.145, 0.22], [0.138, 0.22], [0.135, 0.17]], "ddf0f0", AT, 0.8, false)
	turned([[0.1465, 0.025], [0.1465, 0.17]], "ffd9e6", AT, 0.5, false)
	turned([[0.135, 0.17], [0, 0.172]], "ffe6ef", AT, 0.2, false)
	for k in 7:
		var a := -1.3 + 0.43 * k
		group(AT + Vector3(sin(a) * 0.148, 0.07 + 0.05 * (k % 2), cos(a) * 0.148), Vector3(0, a, 0), 1.0, func() -> void:
			bloom(Vector3.ZERO, 7, 0.022, 0.014, ["fffdf6", "ff9ac0", "ffd23f"][k % 3], "ffc527" if k % 3 else "ff8a3c", 0.012, 1.5))
	flame(AT + Vector3(0, 0.185, 0), 1.15)
	beside("cut_lilies", Vector3(0.24, 0, 0.1), 1.1)


func restoring_candle() -> void:   # three red pillars, wax run down
	plate_of(AT, 0.24, "3a2f28")
	for p: Array in [[-0.1, 0.24, 0.06, -0.04], [0.03, 0.33, 0.065, -0.06], [0.06, 0.15, 0.06, 0.09]]:
		var at := AT + Vector3(p[0], 0.02, p[3])
		drum(at, p[2], p[1], "d8342b", 0.25)
		for k in 6:
			var a: float = TAU * k / 6 + p[1] * 9.0
			rod([at + Vector3(cos(a) * p[2] * 0.85, p[1], sin(a) * p[2] * 0.85), at + Vector3(cos(a) * p[2] * 1.06, p[1] - 0.015, sin(a) * p[2] * 1.06), at + Vector3(cos(a) * p[2] * 1.07, p[1] - 0.05 - 0.03 * (k % 3), sin(a) * p[2] * 1.07)], [0.013, 0.013, 0.012], "f0574a", 0.35, 8)
		flame(at + Vector3(0, p[1] + 0.008, 0))
	beside("ghost_chili", Vector3(0.27, 0, 0.1), 1.0)


func plate_of(at: Vector3, r: float, col: String) -> void:
	turned([[0, 0], [r * 0.7, 0], [r, 0.022], [r, 0.03], [r * 0.7, 0.014], [0, 0.014]], col, at, 0.4, false)


func meditation_candle() -> void:   # a bowl candle with balanced stones by it
	turned([[0, 0], [0.07, 0], [0.08, 0.012], [0.15, 0.08], [0.165, 0.14], [0.158, 0.142], [0.14, 0.11]], "7f9a8a", AT + Vector3(-0.05, 0, 0), 0.4)
	turned([[0.148, 0.12], [0, 0.124]], "f0e6c8", AT + Vector3(-0.05, 0, 0), 0.2, false)
	for k in 3:
		flame(AT + Vector3(-0.05, 0.13, 0) + Vector3(cos(TAU * k / 3 + 0.5), 0, sin(TAU * k / 3 + 0.5)) * 0.06, 0.95)
	for k in 4:
		ball(AT + Vector3(0.19 + 0.005 * (k % 2), 0.03 + 0.052 * k - 0.003 * k * k, 0.09), 0.085 - 0.014 * k, ["6f7a80", "9aa5aa", "59636a", "b5bfc2"][k], Vector3(1, 0.4, 0.85), 0.2)
	beside("green_tea", Vector3(0.27, 0, -0.04), 1.2)


func transcendent_candle() -> void:   # tall tapers in a brass branch
	turned([[0, 0], [0.11, 0], [0.12, 0.012], [0.06, 0.035], [0.02, 0.06], [0.018, 0.16], [0, 0.16]], GOLD, AT, 0.6)
	for side: float in [-1.0, 1.0]:
		rod([AT + Vector3(0, 0.1, 0), AT + Vector3(0.1 * side, 0.08, 0), AT + Vector3(0.15 * side, 0.15, 0)], [0.014, 0.014, 0.014], GOLD, 0.6)
	for p: Array in [[-0.15, 0.15, 0.2, "ffe66a"], [0.0, 0.16, 0.28, "c9a6f0"], [0.15, 0.15, 0.2, "ffb0cc"]]:
		var at := AT + Vector3(p[0], p[1], 0)
		turned([[0, 0], [0.02, 0], [0.045, 0.02], [0.045, 0.028], [0, 0.028]], GOLD, at, 0.6, false)
		drum(at + Vector3(0, 0.025, 0), 0.027, p[2], p[3], 0.3, 0.021)
		flame(at + Vector3(0, 0.032 + p[2], 0), 0.95)
	beside("daffodils", Vector3(0.25, 0, 0.1), 1.05)


# ---------------------------------------------------------------- cloth


func cotton_wash_cloth() -> void:   # folded squares in a ribbon
	for k in 4:
		box(AT + Vector3(-0.19, 0.055 * k, -0.15), AT + Vector3(0.19, 0.055 * k + 0.052, 0.15), ["fffdf6", "bfe3ea", "fffdf6", "ffd6df"][k], 0.022)
		box(AT + Vector3(-0.192, 0.055 * k + 0.018, 0.05), AT + Vector3(0.192, 0.055 * k + 0.034, 0.1515), ["bfe3ea", "fffdf6", "ffd6df", "fffdf6"][k], 0.004)
	box(AT + Vector3(-0.03, 0, -0.152), AT + Vector3(0.03, 0.224, 0.155), "4f9fb8", 0.006, 0.1)
	bow(AT + Vector3(0, 0.235, 0.05), 0.1, "4f9fb8")
	beside("cotton", Vector3(0.25, 0, 0.1), 1.15)


func wool_blanket() -> void:   # a rolled plaid, strapped, its fringe loose
	group(AT + Vector3(0, 0.15, 0), Vector3(0, 0.35, PI / 2), 1.0, func() -> void:
		drum(Vector3(0, -0.24, 0), 0.145, 0.48, "c0473a", 0.0)
		for k in 7:
			ring(Vector3(0, -0.2 + 0.067 * k, 0), 0.1455, 0.006 if k % 2 else 0.013, "f3e4cc" if k % 2 else "2f5d6b", 0)
		for k in 12:
			rod([Vector3(cos(TAU * k / 12) * 0.147, -0.235, sin(TAU * k / 12) * 0.147), Vector3(cos(TAU * k / 12) * 0.147, 0.235, sin(TAU * k / 12) * 0.147)], [0.005, 0.005], "f3e4cc", 0, 6)
		for side: float in [-1.0, 1.0]:
			for k in 4:
				ring(Vector3(0, 0.2402 * side, 0), 0.03 + 0.03 * k, 0.007, "f3e4cc" if k % 2 else "8a2f26", 0)
		for y: float in [-0.12, 0.12]:
			ring(Vector3(0, y, 0), 0.152, 0.013, "7a4a2a", 0.2))
	beside("wool", Vector3(0.26, 0, 0.12), 1.05)


func feather_pillow() -> void:   # plump, striped, feathers about
	group(AT + Vector3(0, 0.02, 0), Vector3(-0.3, 0.2, 0), 1.0, func() -> void:
		var c := Vector3(0, 0.16, 0)
		ball(c, 0.24, "f6f9fc", Vector3(1, 0.72, 0.42), 0.0)
		for k in 4:
			var corner := Vector3(0.19 * (1 if k % 2 else -1), 0.125 * (1 if k < 2 else -1), 0)
			rod([c + corner * 0.45, c + corner * 0.9, c + corner * 1.16], [0.09, 0.055, 0.018], "f6f9fc", 0, 12)
			ball(c + corner * 1.2, 0.022, "5d8fc4", Vector3.ONE, 0)
		for k in 5:
			var x := -0.14 + 0.07 * k
			var bulge := sqrt(maxf(1.0 - pow(x / 0.245, 2), 0.05))
			rod([c + Vector3(x * 1.08, -0.165 * bulge, 0.03), c + Vector3(x, 0, 0.101 * bulge), c + Vector3(x * 1.08, 0.165 * bulge, 0.03)], [0.006, 0.008, 0.006], "7fb0e0", 0, 6))
	beside("feathers", Vector3(0.26, 0, 0.1), 1.1)
