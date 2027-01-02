class_name FoodModels
extends RefCounted
## Bowls of food, one shape for them all with its own colours, and one larger thing on top that says what it is.

const FINDS := ["s_old_shell", "s_marks", "s_sock", "s_doorway", "k_spoon", "k_key", "k_button", "k_sea_glass", "k_kite_bow", "k_paper_boat", "ticket_punch", "k_label", "k_cowrie", "k_sand_dollar", "k_urchin", "k_stopper", "k_argonaut", "k_golden_cowrie"]  ## Finds from the headland, the cove, the gull the tide and Wren, and what lies on a beach now and then (core/washed.gd).

## Dishes with a `form` share one drawing in these two colours, repainted for each, so they add little to the download.
const FORMS := ["mussels", "soup", "roast", "cakes", "toasted", "sweets", "pudding", "baked", "salad", "tea", "drink", "parcels", "skewers", "squares", "chips", "loaf",
	"crumble", "cake", "honey", "jam"]
const FOOD := Color(1.0, 0.0, 0.0)
const BITS := Color(0.0, 0.0, 1.0)
const CREAM_STRAW := Color("f2e6cc")

static var _made := {}
static var _bare := false  ## While only what is in a bowl is being drawn.


static func bowl(dish: String) -> ArrayMesh:
	if not _made.has(dish):
		var about := Kitchen.about(dish)
		if about.has("form"):
			_made[dish] = _painted(form(about.form), Color(about.color), Color(about.bits))
		else:
			var m := MeshKit.new(hash(dish) % 1000)
			_bowl(m, dish, about)
			_made[dish] = m.mesh()
	return _made[dish]


static func form(id: String, bare := false) -> ArrayMesh:
	var key := ("bare:" if bare else "form:") + id
	if not _made.has(key):
		var m := MeshKit.new(FORMS.find(id) + 40)
		_bare = bare
		_form(m, id)
		_bare = false
		_made[key] = m.mesh()
	return _made[key]


## A dish without its bowl or its plate, for one of the player's own.
static func contents(dish: String) -> ArrayMesh:
	var key := "in:" + dish
	if not _made.has(key):
		var about := Kitchen.about(dish)
		if about.has("form"):
			_made[key] = _painted(form(about.form, true), Color(about.color), Color(about.bits))
		else:
			var m := MeshKit.new(hash(dish) % 1000)
			_bare = true
			_bowl(m, dish, about)
			_bare = false
			_made[key] = m.mesh()
	return _made[key]


## The same shape with its two stand-in colours changed for real ones. The stored light in the alpha stays.
static func _painted(mesh: Mesh, food: Color, bits: Color) -> ArrayMesh:
	return Better.repainted(mesh, func(colors: PackedColorArray) -> void:
		for i in colors.size():
			var c := colors[i]
			if c.g < 0.02 and maxf(c.r, c.b) > 0.3:
				var to := food * c.r + bits * c.b
				colors[i] = Color(to.r, to.g, to.b, c.a))


## The bowl itself, with what is in it up to a little under the rim.
static func _clay(m: MeshKit, fill: Color) -> void:
	if not _bare:
		m.surf(18, 8, func(u: float, v: float) -> Vector3:
			var r: float = [0.0, 0.075, 0.085, 0.13, 0.165, 0.18, 0.165, 0.155, 0.15][roundi(v * 8)]
			var y: float = [0.0, 0.0, 0.02, 0.045, 0.085, 0.13, 0.132, 0.115, 0.11][roundi(v * 8)]
			return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color:
				return Color("f3ead6") if v > 0.55 else Color("6fa0a8"), true)
	m.ball(Vector3(0, 0.108, 0), Vector3(0.155, 0.022, 0.155), fill, 14, 5)


## A plain plate for things that stand up, and a cup for things to drink. Both sit where the bowl would.
static func _plate(m: MeshKit) -> void:
	if _bare:
		return
	m.surf(20, 7, func(u: float, v: float) -> Vector3:
		var r: float = [0.0, 0.09, 0.10, 0.175, 0.19, 0.175, 0.10, 0.0][roundi(v * 7)]
		var y: float = [0.0, 0.0, 0.018, 0.052, 0.062, 0.062, 0.042, 0.040][roundi(v * 7)]
		return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("f3ead6") if v > 0.5 else Color("6fa0a8"), true)


static func _cup(m: MeshKit, tall: float, fill: Color, glaze: Color) -> void:
	m.surf(16, 8, func(u: float, v: float) -> Vector3:
		var r: float = [0.0, 0.070, 0.085, 0.098, 0.106, 0.112, 0.100, 0.094, 0.090][roundi(v * 8)]
		var y: float = [0.0, 0.0, 0.10, 0.45, 0.80, 1.0, 1.0, 0.93, 0.84][roundi(v * 8)]
		return Vector3(cos(u * TAU) * r, y * tall, sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("f3ead6") if v > 0.55 else glaze, true)
	m.ball(Vector3(0, tall * 0.84, 0), Vector3(0.094, 0.012, 0.094), fill, 14, 4)
	m.tube([Vector3(0.095, tall * 0.78, 0), Vector3(0.165, tall * 0.70, 0), Vector3(0.160, tall * 0.36, 0), Vector3(0.088, tall * 0.26, 0)], [0.014, 0.015, 0.015, 0.014], glaze, 6, 9)


static func _form(m: MeshKit, id: String) -> void:
	var leaf := Color("5f9a50")
	if id in ["tea", "drink"]:
		_cup(m, 0.17 if id == "tea" else 0.23, FOOD, Color("6fa0a8") if id == "tea" else Color("d98a5a"))
	elif id in ["parcels", "skewers", "squares", "chips", "loaf", "cake", "honey"]:
		_plate(m)
	elif id == "jam":
		pass  # It stands in its own jar.
	else:
		_clay(m, leaf if id == "salad" else BITS if id == "sweets" else FOOD)
	match id:
		"soup":
			for i in 7:
				var a := i * 2.4
				m.ball(Vector3(cos(a) * 0.024 * (1.0 + 0.62 * i), 0.128, sin(a) * 0.024 * (1.0 + 0.62 * i)), Vector3(0.024, 0.014, 0.020), BITS, 7, 4)
			m.blade(Vector3(0.02, 0.125, 0), Vector3(0.05, 0.06, 0.02), 0.030, leaf, Color("b3d56a"), 0.2, 0.0)
		"roast":
			for p: Vector3 in [Vector3(0, 0.135, 0.0), Vector3(0.05, 0.15, 0.035), Vector3(-0.05, 0.15, 0.02), Vector3(0.0, 0.165, -0.035)]:
				m.ball(p, Vector3(0.072, 0.045, 0.066), FOOD, 9, 6, 0.10)
			m.ball(Vector3(0.0, 0.205, 0.0), Vector3(0.036, 0.014, 0.032), BITS, 8, 4)
		"cakes":
			for i in 4:
				var p := Vector3([-0.07, 0.07, 0.0, 0.0][i], [0.135, 0.135, 0.135, 0.185][i], [0.03, 0.035, -0.07, 0.0][i])
				m.ball(p, Vector3(0.070, 0.026, 0.066), FOOD, 11, 6)
				m.ball(p + Vector3(0, 0.022, 0), Vector3(0.040, 0.011, 0.036), BITS, 8, 4)
		"toasted":
			for i in 8:
				var a := i * 2.4
				m.tube([Vector3(cos(a) * 0.10, 0.13, sin(a) * 0.10), Vector3(cos(a + 0.5) * 0.065, 0.158, sin(a + 0.5) * 0.065), Vector3(cos(a + 1.0) * 0.02, 0.14, sin(a + 1.0) * 0.02)], [0.010, 0.016, 0.008], FOOD if i % 3 else BITS, 5, 5)
		"sweets":
			for i in 6:
				var a := i * TAU / 5.0
				var p := Vector3(cos(a) * 0.080, 0.142, sin(a) * 0.080) if i < 5 else Vector3(0, 0.160, 0)
				m.ball(p, Vector3(0.036, 0.030, 0.036), FOOD, 8, 6)
				m.ball(p + Vector3(0, 0.030, 0), 0.011, BITS, 6, 4)
		"pudding":
			m.surf(18, 6, func(u: float, v: float) -> Vector3:
				var r: float = [0.0, 0.052, 0.074, 0.088, 0.100, 0.112, 0.112][roundi(v * 6)]
				var ribs := 1.0 + 0.05 * cos(u * TAU * 9.0)
				return Vector3(cos(u * TAU) * r * ribs, [0.225, 0.224, 0.212, 0.175, 0.140, 0.115, 0.10][roundi(v * 6)], sin(u * TAU) * r * ribs), FOOD, true)
			m.ball(Vector3(0, 0.226, 0), Vector3(0.050, 0.010, 0.050), BITS, 12, 4)
			for i in 5:
				var a := i * TAU / 5.0 + 0.4
				m.ball(Vector3(cos(a) * 0.130, 0.130, sin(a) * 0.130), 0.015, BITS, 7, 5)
		"baked":
			for z: float in [-0.055, 0.0, 0.055]:
				var p := Vector3(0, 0.138 + 0.012 * float(z == 0.0), z)
				m.tube([p + Vector3(-0.10, 0.028, 0), p + Vector3(0, 0, 0.012), p + Vector3(0.10, 0.028, 0)], [0.016, 0.032, 0.016], FOOD, 7, 7)
				m.ball(p + Vector3(0.02, 0.032, 0.012), Vector3(0.030, 0.010, 0.016), BITS, 7, 4)
		"mussels":
			for i in 7:
				var a := i * 2.4
				var at := Vector3(cos(a), 0, sin(a)) * 0.040 * sqrt(float(i)) + Vector3(0, 0.150 - 0.004 * i, 0)
				for side: float in [-1.0, 1.0]:  # Open, with what is in it between the two halves.
					m.xf = Transform3D(Basis(Vector3.UP, a * 1.7) * Basis(Vector3.RIGHT, 0.45 * side), at + Vector3(0, 0.008, 0))
					m.ball(Vector3(0, 0.0, 0.020 * side), Vector3(0.050, 0.030, 0.012), Color("2f3b58"), 9, 5)
				m.xf = Transform3D.IDENTITY
				m.ball(at + Vector3(0, 0.014, 0), Vector3(0.026, 0.016, 0.018), BITS, 7, 4)
		"salad":
			for i in 9:
				var a := i * 2.4
				var out := Vector3(cos(a), 0, sin(a))
				m.blade(out * 0.035 + Vector3(0, 0.115, 0), out * 0.085 + Vector3(0, 0.055 + 0.008 * (i % 3), 0), 0.050, leaf, Color("b3d56a"), 0.35, 0.0)
			for i in 6:
				var a := i * 2.4 + 0.7
				m.ball(Vector3(cos(a) * (0.03 + 0.012 * i), 0.160 - 0.004 * i, sin(a) * (0.03 + 0.012 * i)), Vector3(0.022, 0.018, 0.022), BITS if i % 2 else FOOD, 7, 5)
		"tea":
			m.blade(Vector3(0.0, 0.142, 0.01), Vector3(0.045, 0.020, 0.015), 0.026, leaf, Color("9fbf8a"), 0.1, 0.0)
			m.ball(Vector3(-0.03, 0.146, 0.02), Vector3(0.024, 0.007, 0.024), BITS, 9, 4)
		"drink":
			m.stick(Vector3(-0.02, 0.12, -0.01), Vector3(0.045, 0.335, -0.03), 0.009, CREAM_STRAW, 7)
			m.xf = Transform3D(Basis(Vector3.RIGHT, 1.35), Vector3(-0.075, 0.235, 0.045))
			m.ball(Vector3.ZERO, Vector3(0.044, 0.010, 0.044), BITS, 12, 4)
			m.xf = Transform3D.IDENTITY
			for p: Vector3 in [Vector3(0.03, 0.200, 0.035), Vector3(-0.02, 0.200, -0.03)]:
				m.ball(p, Vector3(0.017, 0.010, 0.017), FOOD, 7, 4)
		"parcels":
			for p: Vector3 in [Vector3(-0.062, 0.078, 0.035), Vector3(0.066, 0.078, 0.022), Vector3(0.0, 0.082, -0.070)]:
				m.ball(p, Vector3(0.058, 0.044, 0.050), leaf, 9, 6)
				m.tube([p + Vector3(-0.061, 0, 0), p + Vector3(0, 0.048, 0), p + Vector3(0.061, 0, 0)], [0.006, 0.006, 0.006], Color("e2cfa4"), 5, 8)
				m.ball(p + Vector3(0, 0.052, 0), 0.012, Color("e2cfa4"), 6, 4)
			m.ball(Vector3(0.0, 0.066, 0.092), Vector3(0.034, 0.022, 0.024), BITS, 8, 5)
			m.ball(Vector3(0.036, 0.062, 0.086), Vector3(0.020, 0.018, 0.020), FOOD, 7, 5)
		"skewers":
			for z: float in [-0.065, 0.0, 0.065]:
				var up := 0.085 + 0.02 * float(z == 0.0)
				m.stick(Vector3(-0.17, up, z), Vector3(0.17, up + 0.012, z), 0.007, Color("7f9a58"), 5)
				for i in 4:
					m.ball(Vector3(-0.095 + i * 0.063, up + 0.004, z), Vector3(0.029, 0.030, 0.030), FOOD if i % 2 == 0 else BITS, 8, 6)
		"squares":
			for i in 5:
				var p := Vector3([-0.062, 0.058, -0.052, 0.062, 0.0][i], [0.072, 0.072, 0.072, 0.072, 0.130][i], [-0.052, -0.058, 0.060, 0.052, 0.0][i])
				var turn := Vector3(0, [0.2, -0.3, 0.5, 0.1, 0.75][i], 0)
				m.box(p, Vector3(0.082, 0.036, 0.082), FOOD, turn, 0.004)
				m.box(p + Vector3(0, 0.025, 0), Vector3(0.080, 0.016, 0.080), BITS, turn, 0.004)
		"chips":
			for i in 12:
				var a := i * 2.4
				var far: float = 0.100 if i < 7 else (0.055 if i < 11 else 0.0)
				var up: float = 0.075 if i < 7 else (0.100 if i < 11 else 0.125)
				m.xf = Transform3D(Basis(Vector3(sin(a), 0, -cos(a)), 0.35), Vector3(cos(a) * far, up, sin(a) * far))
				m.ball(Vector3.ZERO, Vector3(0.050, 0.009, 0.042), FOOD, 10, 4)
			m.xf = Transform3D.IDENTITY
			m.ball(Vector3(0.02, 0.142, 0.01), Vector3(0.026, 0.010, 0.022), BITS, 8, 5)
		"loaf":
			m.surf(16, 9, func(u: float, v: float) -> Vector3:
				var x := (v - 0.5) * 0.24
				var end := pow(sin(PI * clampf(v, 0.0, 1.0)), 0.28)
				var a := u * TAU
				return Vector3(x, 0.105 + sin(a) * 0.062 * end * (1.0 if sin(a) > 0.0 else 0.85), cos(a) * 0.072 * end), FOOD, true)
			for i in 4:
				m.ball(Vector3(-0.072 + i * 0.048, 0.166 - 0.004 * absf(i - 1.5), 0), Vector3(0.020, 0.009, 0.034), BITS, 8, 4)
			m.box(Vector3(0.105, 0.066, 0.075), Vector3(0.024, 0.026, 0.078), FOOD, Vector3(0, 0.9, 0), 0.004)
		"crumble":
			m.ball(Vector3(0.0, 0.118, 0.0), Vector3(0.148, 0.026, 0.148), FOOD, 14, 5)
			for i in 20:
				var a := i * 2.4
				var far := 0.030 * sqrt(float(i))
				m.ball(Vector3(cos(a) * far, 0.146 - 0.0009 * i, sin(a) * far), Vector3(0.021, 0.014, 0.019), BITS, 6, 4, 0.12)
		"honey":  # Two slices, with honey running off them, and the jar it came from.
			for p: Array in [[Vector3(-0.055, 0.078, 0.045), 0.25], [Vector3(-0.035, 0.108, 0.005), -0.35]]:
				m.xf = Transform3D(Basis(Vector3.UP, p[1]), p[0])
				m.ball(Vector3.ZERO, Vector3(0.088, 0.020, 0.066), Color("c98f52"), 14, 5)
				m.ball(Vector3(0, 0.009, 0), Vector3(0.078, 0.016, 0.057), Color("f3dfb4"), 12, 5)
				m.ball(Vector3(0.008, 0.019, 0.004), Vector3(0.060, 0.013, 0.044), FOOD, 11, 5)
				m.ball(Vector3(0.040, 0.004, 0.052), Vector3(0.016, 0.026, 0.012), FOOD, 7, 5)
			m.xf = Transform3D.IDENTITY
			m.tube([Vector3(0.088, 0.045, -0.055), Vector3(0.088, 0.060, -0.055), Vector3(0.088, 0.150, -0.055), Vector3(0.088, 0.170, -0.055)], [0.046, 0.058, 0.058, 0.046], FOOD, 12, 6)
			m.ball(Vector3(0.088, 0.178, -0.055), Vector3(0.060, 0.022, 0.060), BITS, 12, 5)
		"jam":  # A round jar with a cloth tied over it.
			m.xf = Transform3D(Basis.IDENTITY, Vector3(0, 0.045 if _bare else 0.0, 0))
			m.surf(18, 7, func(u: float, v: float) -> Vector3:
				var r: float = [0.0, 0.080, 0.100, 0.108, 0.106, 0.092, 0.076, 0.076][roundi(v * 7)]
				var y: float = [0.0, 0.0, 0.022, 0.070, 0.125, 0.160, 0.176, 0.200][roundi(v * 7)]
				return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r), FOOD, true)
			m.surf(28, 5, func(u: float, v: float) -> Vector3:
				var r: float = [0.0, 0.070, 0.088, 0.084, 0.118, 0.134][roundi(v * 5)]
				var y: float = [0.222, 0.220, 0.206, 0.182, 0.164, 0.150][roundi(v * 5)]
				var fold := 1.0 + 0.10 * smoothstep(0.6, 1.0, v) * cos(u * TAU * 7.0)
				return Vector3(cos(u * TAU) * r * fold, y, sin(u * TAU) * r * fold), BITS, false)
			var string := []
			var thick := []
			for i in 13:
				string.append(Vector3(cos(i * TAU / 12.0) * 0.088, 0.183, sin(i * TAU / 12.0) * 0.088))
				thick.append(0.008)
			m.tube(string, thick, Color("f3ead6"), 6, 14)
			m.ball(Vector3(0, 0.090, 0.103), Vector3(0.046, 0.030, 0.012), Color("f3ead6"), 10, 6)  # What is in it, once somebody writes it down.
			m.xf = Transform3D.IDENTITY
		"cake":
			for tier: Array in [[0.125, 0.045, 0.110], [0.080, 0.118, 0.172]]:
				m.surf(20, 4, func(u: float, v: float) -> Vector3:
					var r: float = [0.90, 1.0, 1.0, 0.93, 0.0][roundi(v * 4)] * tier[0]
					return Vector3(cos(u * TAU) * r, [tier[1], tier[1] + 0.008, tier[2] - 0.010, tier[2], tier[2] + 0.002][roundi(v * 4)], sin(u * TAU) * r), FOOD, true)
				m.surf(24, 8, func(u: float, v: float) -> Vector3:
					var a := v * TAU
					var drip := 0.010 * maxf(0.0, sin(u * TAU * 7.0))
					return Vector3(cos(u * TAU) * (tier[0] * 0.93 + 0.014 * cos(a)), tier[2] - drip + 0.013 * sin(a), sin(u * TAU) * (tier[0] * 0.93 + 0.014 * cos(a))), Color("f6efda"), true)
			for i in 7:
				var a := i * TAU / 7.0
				m.ball(Vector3(cos(a) * 0.104, 0.130, sin(a) * 0.104), 0.013, BITS, 7, 5)
			m.stick(Vector3(0, 0.172, 0), Vector3(0, 0.245, 0), 0.008, BITS, 7)
			m.glow = 0.8
			m.ball(Vector3(0, 0.262, 0), Vector3(0.010, 0.019, 0.010), Color("ffd27a"), 7, 6)
			m.glow = 0.0


static func _bowl(m: MeshKit, dish: String, about: Dictionary) -> void:
	var food := Color(about.color)
	var bits := Color(about.bits)
	if not _bare:
		m.surf(18, 8, func(u: float, v: float) -> Vector3:
			var r: float = [0.0, 0.075, 0.085, 0.13, 0.165, 0.18, 0.165, 0.155, 0.15][roundi(v * 8)]
			var y: float = [0.0, 0.0, 0.02, 0.045, 0.085, 0.13, 0.132, 0.115, 0.11][roundi(v * 8)]
			return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color:
				return Color("f3ead6") if v > 0.55 else Color("6fa0a8"), true)
	m.ball(Vector3(0, 0.108, 0), Vector3(0.155, 0.022, 0.155), food, 14, 5)
	match dish:
		"roast_taro", "rosemary_taro":
			for p: Vector3 in [Vector3(-0.05, 0.14, 0.03), Vector3(0.06, 0.14, 0.04), Vector3(0, 0.15, -0.06)]:
				m.ball(p, Vector3(0.062, 0.05, 0.055), food, 9, 6, 0.08)
				m.ball(p + Vector3(0, 0.035, 0.01), Vector3(0.036, 0.018, 0.032), bits, 7, 4)
		"berry_cakes":
			for p: Vector3 in [Vector3(-0.06, 0.145, 0.035), Vector3(0.065, 0.145, 0.03), Vector3(0, 0.15, -0.06)]:
				m.ball(p, Vector3(0.066, 0.036, 0.062), food, 10, 6)
				m.ball(p + Vector3(0, 0.04, 0), 0.022, bits, 7, 5)
		"toasted_coconut":
			for i in 7:
				var a := i * 2.4
				m.tube([Vector3(cos(a) * 0.09, 0.13, sin(a) * 0.09), Vector3(cos(a + 0.5) * 0.06, 0.155, sin(a + 0.5) * 0.06), Vector3(cos(a + 1.0) * 0.02, 0.14, sin(a + 1.0) * 0.02)], [0.010, 0.016, 0.008], food if i % 3 else bits, 5, 5)
		"pandanus_sweets":
			for i in 5:
				var a := i * TAU / 5.0
				m.ball(Vector3(cos(a) * 0.075, 0.145, sin(a) * 0.075), Vector3(0.036, 0.030, 0.036), food, 8, 6)
				m.ball(Vector3(cos(a) * 0.075, 0.176, sin(a) * 0.075), 0.011, bits, 6, 4)
		"coconut_lime_pudding":
			m.ball(Vector3(0, 0.145, 0), Vector3(0.095, 0.062, 0.095), food, 14, 8)
			for i in 5:
				var a := i * TAU / 5.0
				m.ball(Vector3(cos(a) * 0.045, 0.196, sin(a) * 0.045), 0.013, bits, 6, 4)
		"banana_coconut_cakes":
			for p: Vector3 in [Vector3(-0.06, 0.145, 0.035), Vector3(0.065, 0.145, 0.03), Vector3(0, 0.15, -0.06)]:
				m.ball(p, Vector3(0.066, 0.036, 0.062), food, 10, 6)
				m.ball(p + Vector3(0, 0.030, 0), Vector3(0.042, 0.014, 0.040), bits, 8, 4)
		"baked_bananas":
			for p: Vector3 in [Vector3(0, 0.14, -0.045), Vector3(0, 0.145, 0.045)]:
				m.tube([p + Vector3(-0.10, 0.025, 0), p + Vector3(0, 0, 0.02), p + Vector3(0.10, 0.025, 0)], [0.018, 0.034, 0.018], food, 7, 7)
				m.ball(p + Vector3(0, 0.032, 0.02), Vector3(0.045, 0.012, 0.018), bits, 7, 4)
		_:
			for i in 6:
				var a := i * 2.4
				m.ball(Vector3(cos(a) * 0.09 * (0.4 + 0.12 * i), 0.128, sin(a) * 0.09 * (0.4 + 0.12 * i)), Vector3(0.028, 0.016, 0.028), bits, 7, 4)
	if "sea_spinach" in about.from:
		m.blade(Vector3(0.02, 0.12, 0), Vector3(0.05, 0.10, 0.02), 0.035, Color("5f9a50"), Color("b3d56a"), 0.2, 0.0)
		m.blade(Vector3(0.0, 0.12, 0.01), Vector3(-0.05, 0.08, 0.03), 0.032, Color("5f9a50"), Color("a3ca5f"), 0.2, 0.0)


## A mended plate, lying flat. What it is painted with goes along with it, see Look.put_mesh.
static func plate(id: String) -> ArrayMesh:
	if not _made.has(id):
		var number := int(id.get_slice(":", 2))
		var mesh := PlateModels.whole(number, Plates.pieces(number))
		mesh.set_meta("paint", PlateModels.paint(Plates.painting(id)))
		_made[id] = mesh
	return _made[id]


## Tipped back a little, so that the long toothed mouth underneath can be seen. Without it, it could be an egg.
static func _cowrie(m: MeshKit, golden: bool) -> void:
	var back := Color("ea9a3e") if golden else Color("e3c79c")
	var rim := Color("fff3dd")
	m.xf = Transform3D(Basis(Vector3.RIGHT, -1.15), Vector3(0, 0.085, 0.03))
	m.surf(24, 14, func(u: float, v: float) -> Vector3:
		var r := sin(PI * v)
		var fat := 1.0 + 0.10 * cos(PI * v)
		var y := cos(u * TAU) * r * 0.105 * fat
		return Vector3(-cos(PI * v) * 0.175, 0.085 + (y if y > 0.0 else y * 0.6), sin(u * TAU) * r * 0.118 * fat),
		func(_u: float, _v: float, p: Vector3) -> Color: return rim.lerp(back, smoothstep(0.035, 0.062, p.y)), true)
	m.ball(Vector3(0, 0.0235, 0), Vector3(0.140, 0.006, 0.014), Color("6b4130"), 12, 4)
	for i in 11:  # The teeth along both lips.
		var x := (i - 5) * 0.022
		for side: float in [-1.0, 1.0]:
			m.ball(Vector3(x, 0.0215, side * 0.013), Vector3(0.006, 0.006, 0.014), Color("fffaf0"), 5, 3)
	if not golden:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for i in 44:  # Its spots, flat on the back.
			var along := rng.randf_range(-0.82, 0.82)
			var over := rng.randf_range(-1.6, 1.6)
			var r := sqrt(1.0 - along * along) * (1.0 - 0.10 * along)
			m.ball(Vector3(along * 0.175, 0.085 + cos(over) * r * 0.105, sin(over) * r * 0.118), Vector3(0.016, 0.008, 0.016) * rng.randf_range(0.7, 1.2), Color("5a3523"), 7, 4)
	m.xf = Transform3D.IDENTITY


## The egg case of an argonaut: a thin white coil, ribbed from the middle outwards, with a row of dark knobs along its keel.
static func _argonaut(m: MeshKit) -> void:
	m.xf = Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 0.0, 0.03))
	var far := func(u: float) -> float: return 0.026 * exp(2.05 * u)
	for side: float in [-1.0, 1.0]:
		m.surf(56, 6, func(u: float, v: float) -> Vector3:
			var turn := u * TAU * 1.35 + 0.9
			var out: float = far.call(u) * v * (1.0 + 0.045 * sin(u * 150.0) * v)
			return Vector3(-cos(turn) * out - 0.02, 0.165 + sin(turn) * out, side * (0.006 + 0.50 * far.call(u) * (1.0 - v * v) * minf(1.0, v * 2.5 + 0.35))),
			func(u: float, v: float, _p: Vector3) -> Color: return Color("fffaf0").lerp(Color("cdb896"), (0.5 - 0.5 * sin(u * 150.0)) * v), false, side < 0.0)
	for i in 20:
		var u := 0.18 + 0.78 * i / 19.0
		var turn := u * TAU * 1.35 + 0.9
		var out: float = far.call(u)
		m.ball(Vector3(-cos(turn) * out - 0.02, 0.165 + sin(turn) * out, 0), Vector3.ONE * (0.004 + 0.006 * u), Color("7a5a44").lerp(Color("e9dcc4"), u), 5, 4)
	m.xf = Transform3D.IDENTITY


# --- Keepsakes --------------------------------------------------------------------------------------------------------


## What the sea brings that is only for keeping.
static func keepsake(id: String) -> ArrayMesh:
	if Plates.is_one(id):
		return plate(id)
	if not _made.has(id):
		var m := MeshKit.new(hash(id) % 1000)
		match id:
			"s_teapot":
				Thumbs.teapot(m)
			"s_steps":
				Thumbs.worn_tile(m)
			"s_hook":
				Thumbs.lamp_glass(m)
			"s_old_shell":
				m.surf(16, 7, func(u: float, v: float) -> Vector3:
					var r: float = [0.0, 0.095, 0.11, 0.145, 0.17, 0.19, 0.165, 0.15][roundi(v * 7)]
					return Vector3(cos(u * TAU) * r, [0.0, 0.0, 0.03, 0.14, 0.24, 0.27, 0.28, 0.22][roundi(v * 7)], sin(u * TAU) * r), Color("c4694a"), true)
				m.ball(Vector3(0, 0.225, 0), Vector3(0.15, 0.02, 0.15), Color("5a4436"), 12, 4)
				m.ball(Vector3(0, 0.12, 0.142), Vector3(0.040, 0.024, 0.012), Color("f0dfc0"), 9, 5)
				m.box(Vector3(0, 0.155, 0.152), Vector3(0.032, 0.030, 0.012), Color("f0dfc0"))
				for x: float in [-1.0, 1.0]:
					m.stick(Vector3(x * 0.03, 0.115, 0.146), Vector3(x * 0.062, 0.095, 0.138), 0.006, Color("f0dfc0"), 5)
			"s_marks":
				m.ball(Vector3(0, 0.13, 0), Vector3(0.10, 0.13, 0.055), Color("6e6a78"), 7, 5, 0.12)
				m.stick(Vector3(0, 0.20, 0), Vector3(0.05, 0.36, 0), 0.035, Color("8b8796"), 6)
			"s_sock":
				m.stick(Vector3(-0.11, 0.03, 0), Vector3(0.13, 0.34, 0), 0.011, Color("d9dde2"), 7)
				m.ball(Vector3(0, 0.10, 0.02), Vector3(0.10, 0.085, 0.08), Color("d9694a"), 12, 8)
				m.tube([Vector3(0.13, 0.33, 0), Vector3(0.18, 0.20, 0.03), Vector3(0.09, 0.12, 0.06)], [0.008, 0.008, 0.008], Color("d9694a"), 5, 10)
			"s_doorway":
				m.ball(Vector3(0, 0.23, 0), Vector3(0.125, 0.115, 0.125), Color("d9a94e"), 16, 10)
				m.tube([Vector3(0, 0.02, 0), Vector3(0, 0.12, 0)], [0.055, 0.045], Color("b98a3c"), 12, 1)
				m.ball(Vector3(0, 0.02, 0), Vector3(0.12, 0.022, 0.12), Color("c99a44"), 14, 4)
			"k_label":
				(load("res://look/models/story/things_5.gd") as GDScript).label(m)
			"k_cowrie", "k_golden_cowrie":
				_cowrie(m, id == "k_golden_cowrie")
			"k_sand_dollar":  # Leaning back a little, or its flower couldn't be seen.
				m.xf = Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0, 0.13, 0))
				m.ball(Vector3.ZERO, Vector3(0.155, 0.032, 0.150), Color("efe6d6"), 22, 7)
				for i in 5:
					var a := i * TAU / 5.0 - PI * 0.5
					m.ball(Vector3(cos(a) * 0.068, 0.027, sin(a) * 0.068), Vector3(0.016, 0.009, 0.016) + Vector3(absf(cos(a)), 0, absf(sin(a))) * 0.028, Color("b79f86"), 8, 4)
				m.ball(Vector3(0, 0.031, 0), Vector3(0.012, 0.007, 0.012), Color("b79f86"), 7, 4)
				m.xf = Transform3D.IDENTITY
			"k_urchin":
				m.surf(30, 12, func(u: float, v: float) -> Vector3:
					var up := PI * (0.06 + 0.90 * v)
					var r := 0.150 * sin(up) * (1.0 + 0.030 * cos(u * TAU * 10.0))
					return Vector3(cos(u * TAU) * r, 0.100 - 0.092 * cos(up), sin(u * TAU) * r),
					func(u: float, _v: float, _p: Vector3) -> Color: return Color("8d5aa6").lerp(Color("e6cfe6"), 0.5 + 0.5 * cos(u * TAU * 10.0)), true)
				m.ball(Vector3(0, 0.190, 0), Vector3(0.020, 0.008, 0.020), Color("4b2f60"), 8, 4)
			"k_stopper":
				m.ball(Vector3(0, 0.26, 0), Vector3(0.095, 0.095, 0.095), Color("7fc7d9"), 9, 6)
				m.tube([Vector3(0, 0.18, 0), Vector3(0, 0.15, 0)], [0.050, 0.075], Color("a9dfe8"), 10, 1)
				m.tube([Vector3(0, 0.15, 0), Vector3(0, 0.01, 0)], [0.056, 0.038], Color("66b3c8"), 10, 1)
			"k_argonaut":
				_argonaut(m)
			"k_spoon":
				m.stick(Vector3(-0.02, 0.02, 0), Vector3(0.02, 0.25, 0), 0.013, Color("d3d8de"), 7)
				m.ball(Vector3(0.028, 0.31, 0), Vector3(0.055, 0.075, 0.018), Color("e6eaee"), 11, 7)
			"k_key":
				m.stick(Vector3(0, 0.02, 0), Vector3(0, 0.24, 0), 0.016, Color("b98a3c"), 7)
				m.tube(range(13).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 12.0) * 0.06, 0.30 + sin(i * TAU / 12.0) * 0.06, 0)),
					range(13).map(func(_i: int) -> float: return 0.016), Color("d9a94e"), 6, 24)
				for y: float in [0.04, 0.09]:
					m.box(Vector3(0.04, y, 0), Vector3(0.07, 0.024, 0.022), Color("b98a3c"))
			"k_button":
				m.ball(Vector3(0, 0.16, 0), Vector3(0.155, 0.155, 0.035), Color("3f74b0"), 18, 8)
				m.ball(Vector3(0, 0.16, 0.018), Vector3(0.105, 0.105, 0.026), Color("5f97cf"), 16, 6)
				for a: float in [0.785, 2.356, 3.927, 5.498]:
					m.ball(Vector3(cos(a) * 0.036, 0.16 + sin(a) * 0.036, 0.042), Vector3(0.013, 0.013, 0.006), Color("1f3a5c"), 6, 4)
			"k_sea_glass":
				m.ball(Vector3(0, 0.035, 0), Vector3(0.17, 0.035, 0.14), Color("f3ead6"), 14, 5)
				for i in 7:
					var a := i * 2.4
					m.xf = Transform3D(Basis(Vector3(cos(a), 0.4, sin(a)).normalized(), 0.9), Vector3(cos(a) * 0.016 * i, 0.085 + 0.024 * (i % 4), sin(a) * 0.013 * i))
					m.ball(Vector3.ZERO, Vector3(0.072, 0.030, 0.050), [Color("5fc4b4"), Color("7fb8e0"), Color("f0f4e4"), Color("8fd07f"), Color("e8a24a"), Color("5fc4b4"), Color("7fb8e0")][i], 8, 5, 0.08)
				m.xf = Transform3D.IDENTITY
			"k_paper_boat":
				m.xf = Transform3D(Basis.from_scale(Vector3.ONE * 0.5), Vector3(0, 0.02, 0))
				TideModels._other(m, "boat")
				m.xf = Transform3D.IDENTITY
			"k_kite_bow":
				for s: float in [-1.0, 1.0]:
					m.ball(Vector3(s * 0.085, 0.22, 0), Vector3(0.088, 0.066, 0.040), Color("d9443c"), 12, 8)
					m.tube([Vector3(s * 0.012, 0.20, 0.0), Vector3(s * 0.045, 0.11, 0.02), Vector3(s * 0.085, 0.02, 0.0)], [0.018, 0.026, 0.012], Color("d9443c"), 6, 8)
				m.ball(Vector3(0, 0.22, 0.012), Vector3(0.036, 0.042, 0.042), Color("f3b23c"), 10, 7)
			"k_glass_float":
				m.ball(Vector3(0, 0.17, 0), 0.165, Color("5fb3a6"), 16, 11)
				for k in 3:
					var turn := Basis(Vector3.UP, k * PI / 3.0)
					m.tube(range(13).map(func(i: int) -> Vector3: return Vector3(0, 0.17, 0) + turn * Vector3(cos(i * TAU / 12.0), sin(i * TAU / 12.0), 0) * 0.17),
						range(13).map(func(_i: int) -> float: return 0.010), Color("e2cfa4"), 5, 24)
				m.ball(Vector3(0, 0.345, 0), Vector3(0.035, 0.025, 0.035), Color("e2cfa4"), 7, 5)
			"k_ice_bell":
				m.surf(16, 6, func(u: float, v: float) -> Vector3:
					var r: float = [0.03, 0.09, 0.115, 0.125, 0.14, 0.18, 0.165][roundi(v * 6)]
					return Vector3(cos(u * TAU) * r, [0.33, 0.31, 0.24, 0.16, 0.09, 0.04, 0.035][roundi(v * 6)], sin(u * TAU) * r), Color("d9a94e"), true)
				m.ball(Vector3(0, 0.035, 0), 0.045, Color("7f624c"), 8, 6)
				m.tube([Vector3(-0.045, 0.33, 0), Vector3(0, 0.40, 0), Vector3(0.045, 0.33, 0)], [0.014, 0.014, 0.014], Color("c9543f"), 5, 8)
			"k_blue_feather":
				m.surf(4, 12, func(u: float, v: float) -> Vector3:
					var w := 0.085 * sin(PI * pow(v, 0.7)) + 0.004
					return Vector3((u - 0.5) * 2.0 * w - 0.12 * v * v + 0.05, 0.05 + 0.34 * v, 0.05 * sin(v * 2.0) - 0.03 * absf(u - 0.5)),
					func(u: float, v: float, _p: Vector3) -> Color: return Color("f2ead8") if absf(u - 0.5) < 0.1 else Color("4f86b8").lerp(Color("22406a"), v), false, false)
				m.ball(Vector3(0.05, 0.03, 0), Vector3(0.09, 0.035, 0.07), Color("b8b2a6"), 9, 5)
			"k_old_mitten":
				m.ball(Vector3(0, 0.20, 0), Vector3(0.11, 0.14, 0.06), Color("7a5cae"), 12, 9)
				m.ball(Vector3(0.115, 0.17, 0.005), Vector3(0.045, 0.075, 0.045), Color("7a5cae"), 9, 7)
				m.tube([Vector3(0, 0.02, 0), Vector3(0, 0.10, 0)], [0.085, 0.088], Color("f2e4c6"), 12, 1)
				m.ball(Vector3(0, 0.22, 0.055), Vector3(0.032, 0.032, 0.014), Color("f6d36b"), 8, 5)
			"ticket_punch":  # Leaning back, so that both it and its ticket are seen.
				m.xf = Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.30).scaled(Vector3.ONE * 1.6), Vector3(0, 0.19, 0))
				FurnitureModels.SETS.finds.draw(m, id, {})
				m.xf = Transform3D.IDENTITY
			_:
				m.ball(Vector3(0, 0.12, 0), 0.12, Color("d8cdb0"), 10, 7, 0.08)
		_made[id] = m.mesh()
	return _made[id]
