class_name CartModels
extends RefCounted
## The crab cart (play/pastimes/carts.gd), what is stacked on it, and the stall it goes to. A cart is half a boat on slices
## of a log. Its own space: the floor of it is the ground, it goes towards z, and x is to its left.

const FLOOR := 0.72  ## Height at which the load stands,
const LOAD := Vector3(0, FLOOR, 0.12)  ## and the middle of that.
const WHEEL := 0.44  ## Half as high as one is.
const WHEELS := [Vector3(-1.46, WHEEL, -0.80), Vector3(1.46, WHEEL, -0.80), Vector3(-1.46, WHEEL, 0.95), Vector3(1.46, WHEEL, 0.95)]
const ROPES := Vector3(0, 0.95, 1.62)  ## Where they are tied.
const WOOD := Color("b98a5c")
const DARK := Color("8a6547")
const CREAM := Color("f6ecd4")
const HALF_WIDE := 1.28

static var _things := {}


static func tub(paint: Dictionary) -> Mesh:
	var m := MeshKit.new(40)
	m.keep_shape = true
	m.stuff = "smooth"
	var c := Color(paint.tub)
	var trim := Color(paint.trim)
	var front := func(v: float) -> float: return pow(maxf(0.0, 1.0 - pow(maxf(v * 2.0 - 1.0, 0.0), 2.6)), 0.6)
	m.surf(16, 18, func(u: float, v: float) -> Vector3:
		var a := PI + u * PI
		var k: float = front.call(v)
		return Vector3(cos(a) * HALF_WIDE * k, 0.86 + sin(a) * 0.46 * (0.5 + 0.5 * k) + 0.30 * pow(v, 3.0), lerpf(-1.20, 1.77, v)),
		func(u: float, v: float, _p: Vector3) -> Color: return trim if absf(u - 0.5) > 0.40 or absf(v - 0.62) < 0.05 else c, false, false)
	m.surf(16, 5, func(u: float, v: float) -> Vector3:
		var a := PI + u * PI
		return Vector3(cos(a) * HALF_WIDE * v, 0.86 + sin(a) * 0.46 * v, -1.20), c.darkened(0.12), false, true)
	for s: float in [-1.0, 1.0]:
		var rim := []
		var thick := []
		for i in 15:
			var v := i / 14.0
			rim.append(Vector3(s * HALF_WIDE * front.call(v), 0.87 + 0.30 * pow(v, 3.0), lerpf(-1.20, 1.77, v)))
			thick.append(0.05)
		m.tube(rim, thick, trim, 7, 22)
	m.stuff = "wood"
	for z: float in [-0.80, 0.95]:
		m.stick(Vector3(-1.5, WHEEL, z), Vector3(1.5, WHEEL, z), 0.06, DARK, 7)
	m.box(Vector3(0, 0.66, 0.06), Vector3(2.0, 0.08, 1.94), WOOD)
	m.stuff = ""
	return m.mesh()


static func wheel(trim: Color) -> Mesh:
	var m := MeshKit.new(3)
	m.stuff = "wood"
	m.keep_shape = true
	for s: float in [-1.0, 1.0]:
		m.surf(20, 4, func(u: float, v: float) -> Vector3: return Vector3(s * (0.13 - 0.02 * v), cos(u * TAU) * WHEEL * v, sin(u * TAU) * WHEEL * v),
			func(_u: float, v: float, _p: Vector3) -> Color: return trim if v < 0.35 else Color("e2bd86").lerp(WOOD, 0.5 + 0.5 * sin(v * 26.0)), true, s > 0)
	m.surf(20, 1, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-0.11, 0.11, v), cos(u * TAU) * WHEEL, sin(u * TAU) * WHEEL), Color("6f5138"), true, false)
	for j in 6:
		var a := j * TAU / 6.0
		m.box(Vector3(0, cos(a) * WHEEL, sin(a) * WHEEL), Vector3(0.24, 0.07, 0.07), Color("5a4230"), Vector3(a, 0, 0))
	return m.mesh()


## Two ropes from the cart to the crab, one long in z and to be stretched.
static func ropes() -> Mesh:
	var m := MeshKit.new(2)
	m.stuff = "cloth"
	for s: float in [-0.35, 0.35]:
		m.tube([Vector3(s, 0, 0), Vector3(s, -0.12, 0.5), Vector3(s * 0.8, 0, 1)], [0.022, 0.022, 0.022], Color("efe2c2"), 6, 8)
	return m.mesh()


# --- What is carried. Each stands on y 0 -------------------------------------------------------------------------------------


static func thing(what: String) -> Mesh:
	if not _things.has(what):
		var m := MeshKit.new(9)
		m.keep_shape = true
		match what:
			"crate": _crate(m, 0.62, 0.28, Color("d9a566"))
			"oranges":
				_crate(m, 0.68, 0.34, Color("c0905a"))
				m.stuff = "smooth"
				for k in 7:
					m.ball(Vector3([-0.2, 0.0, 0.2, -0.12, 0.12, -0.2, 0.2][k], 0.33, [-0.2, -0.22, -0.18, 0.0, 0.02, 0.2, 0.2][k]), 0.115, Color("e9933c") if k % 2 else Color("df7f2e"), 12, 8)
			"jar": _jar(m, 0.27, 0.42, Color("3d8f92"))
			"small_jar": _jar(m, 0.20, 0.28, Color("c9587c"))
			"plates":
				for k in 6:
					_turned(m, [[0.0, 0.0], [0.16, 0.0], [0.27, 0.025], [0.26, 0.035], [0.15, 0.012], [0.0, 0.012]], Color("f4efe4") if k % 2 else Color("9fc4cf"), 0.028 * k)
			"cups":
				for k in 3:
					for i in 2 + int(k == 0):
						var a := i * TAU / (2 + int(k == 0)) + k
						var at := Vector3(cos(a), 0, sin(a)) * (0.13 if k < 2 else 0.10)
						_turned(m, [[0.0, 0.0], [0.07, 0.0], [0.10, 0.10], [0.095, 0.105], [0.0, 0.02]], [Color("f4efe4"), Color("e0847a"), Color("f0b93f")][(i + k) % 3], 0.11 * k, at)
			"teapot":
				_turned(m, [[0.0, 0.0], [0.13, 0.0], [0.20, 0.10], [0.19, 0.19], [0.09, 0.25], [0.0, 0.27]], Color("4a6fb5"))
				m.ball(Vector3(0, 0.29, 0), 0.035, CREAM, 10, 6)
				m.tube([Vector3(0.17, 0.10, 0), Vector3(0.27, 0.14, 0), Vector3(0.31, 0.24, 0)], [0.045, 0.035, 0.026], Color("4a6fb5"), 9, 8)
				m.tube([Vector3(-0.16, 0.21, 0), Vector3(-0.29, 0.20, 0), Vector3(-0.28, 0.09, 0), Vector3(-0.17, 0.06, 0)], [0.022, 0.024, 0.024, 0.022], CREAM, 8, 12)
			"cushion":
				m.stuff = "cloth"
				m.ball(Vector3(0, 0.12, 0), Vector3(0.36, 0.13, 0.36), Color("e0847a"), 20, 10)
				m.ball(Vector3(0, 0.245, 0), 0.03, Color("f0b93f"), 8, 5)
				m.tube(range(17).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 16.0) * 0.36, 0.12, sin(i * TAU / 16.0) * 0.36)), range(17).map(func(_i: int) -> float: return 0.022), Color("f0b93f"), 6, 24)
			"lantern":
				m.stuff = "wood"
				for y: float in [0.03, 0.33]:
					m.box(Vector3(0, y, 0), Vector3(0.34, 0.05, 0.34), DARK)
				for k in 4:
					m.box(Vector3(0.14 * (1 if k % 2 else -1), 0.18, 0.14 * (1 if k < 2 else -1)), Vector3(0.035, 0.28, 0.035), DARK)
				m.stuff = "cloth"
				m.ball(Vector3(0, 0.18, 0), Vector3(0.12, 0.13, 0.12), Color("ffdf8f"), 12, 8)
				m.stuff = ""
				m.tube([Vector3(-0.08, 0.35, 0), Vector3(0, 0.41, 0), Vector3(0.08, 0.35, 0)], [0.014, 0.014, 0.014], Color("5a4230"), 6, 10)
			"cake": _layer(m, 0.34, 0.25, Color("f7e7d0"), Color("c9587c"), 12)
			"cake_middle": _layer(m, 0.25, 0.21, Color("f0c9c4"), Color("f7f0e2"), 9)
			"cake_top":
				_layer(m, 0.16, 0.16, Color("f7e7d0"), Color("c9587c"), 6)
				m.ball(Vector3(0, 0.19, 0), 0.05, Color("c0392b"), 10, 6)
			"melon":
				m.stuff = "smooth"
				m.surf(20, 12, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * sin(v * PI), cos(v * PI) * 0.92 + 0.92, sin(u * TAU) * sin(v * PI)) * 0.19,
					func(u: float, _v: float, _p: Vector3) -> Color: return Color("3f7d3a") if fposmod(u * 9.0, 1.0) < 0.45 else Color("8fbf5a"), true, true)
				m.stick(Vector3(0, 0.34, 0), Vector3(0.03, 0.40, 0), 0.016, Color("7a5a38"), 5)
		m.stuff = ""
		_things[what] = m.mesh()
	return _things[what]


static func _crate(m: MeshKit, w: float, h: float, c: Color) -> void:
	m.stuff = "wood"
	for s: float in [-1.0, 1.0]:
		for k in 2:
			m.box(Vector3(0, h * (0.27 + 0.46 * k), s * w * 0.5), Vector3(w, h * 0.34, 0.035), c)
			m.box(Vector3(s * w * 0.5, h * (0.27 + 0.46 * k), 0), Vector3(0.035, h * 0.34, w), c.lightened(0.06))
		for q: float in [-1.0, 1.0]:
			m.box(Vector3(s * w * 0.47, h * 0.5, q * w * 0.47), Vector3(0.06, h, 0.06), c.darkened(0.15))
	m.box(Vector3(0, h * 0.86, 0), Vector3(w * 0.96, 0.03, w * 0.96), c.darkened(0.08))


static func _turned(m: MeshKit, line: Array, c: Color, up := 0.0, at := Vector3.ZERO) -> void:
	m.stuff = ""
	m.surf(20, line.size() * 2, func(u: float, v: float) -> Vector3:
		var k := v * (line.size() - 1)
		var i := mini(int(k), line.size() - 2)
		var r := lerpf(line[i][0], line[i + 1][0], k - i)
		return at + Vector3(cos(u * TAU) * r, up + lerpf(line[i][1], line[i + 1][1], k - i), -sin(u * TAU) * r), c, true, true)


static func _jar(m: MeshKit, r: float, h: float, c: Color) -> void:
	m.stuff = ""
	m.surf(20, 12, func(u: float, v: float) -> Vector3:
		var k := (0.62 + 0.55 * sin(clampf(v * 1.15, 0.0, 1.0) * PI * 0.86)) * r if v <= 0.9 else r * 0.66
		return Vector3(cos(u * TAU) * k, v * h, sin(u * TAU) * k),
		func(_u: float, v: float, _p: Vector3) -> Color: return CREAM if v > 0.86 or v < 0.06 or absf(v - 0.55) < 0.04 else c, true, true)
	m.surf(20, 5, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * r * 0.74 * (1.0 - v), h + 0.16 * r * sin(v * PI * 0.5), sin(u * TAU) * r * 0.74 * (1.0 - v)), c.darkened(0.08), true, true)
	m.ball(Vector3(0, h + 0.22 * r, 0), r * 0.16, CREAM, 10, 6)


static func _layer(m: MeshKit, r: float, h: float, c: Color, icing: Color, dots: int) -> void:
	m.stuff = "smooth"
	_turned_smooth(m, r, h, c)
	for i in dots:
		var a := i * TAU / dots
		m.ball(Vector3(cos(a) * r * 0.94, h, sin(a) * r * 0.94), r * 0.16, icing, 8, 5)


static func _turned_smooth(m: MeshKit, r: float, h: float, c: Color) -> void:
	m.surf(24, 8, func(u: float, v: float) -> Vector3:
		var k := v * 2.0
		return Vector3(cos(u * TAU) * r * minf(1.0, 2.0 - k), h * minf(k, 1.0), sin(u * TAU) * r * minf(1.0, 2.0 - k)), c, true, true)


# --- The stall -------------------------------------------------------------------------------------------------------------------


const COUNTER := 0.85  ## How high it is.


## Its front is towards z.
static func stall() -> Mesh:
	var m := MeshKit.new(11)
	m.keep_shape = true
	m.stuff = "wood"
	m.box(Vector3(0, 0.80, 0), Vector3(2.5, 0.09, 0.80), Color("c99a63"))
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * 1.1, 0.40, 0.26), Vector3(0.10, 0.80, 0.10), Color("96694a"))
		for z: float in [-0.85, 0.42]:
			m.stick(Vector3(s * 1.25, -0.6, z), Vector3(s * 1.25, 2.35 + 0.25 * float(z < 0), z), 0.055, Color("96694a"), 8)
	for k in 6:
		m.box(Vector3(-1.0 + k * 0.4, 0.42, 0.36), Vector3(0.38, 0.66, 0.04), [Color("3d8f92"), Color("46999a")][k % 2])
	m.stuff = "cloth"
	m.surf(28, 10, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-1.45, 1.45, u), lerpf(2.66, 2.22, v) - 0.10 * sin(v * PI) - (0.10 * absf(sin(u * PI * 7.0)) if v > 0.95 else 0.0), lerpf(-0.95, 0.72, v)),
		func(u: float, _v: float, _p: Vector3) -> Color: return Color("d9563f") if int(u * 7.0) % 2 == 0 else CREAM, false, false)
	m.stuff = ""
	return m.mesh()
