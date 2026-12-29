class_name CoveModels
extends RefCounted
## What people have made in Washing Cove: patched huts, washing, painted pebbles, glass floats and pots of geraniums.

const CLAY := Color("b9603f")
const BRICK := Color("a2452f")
const MUSTARD := Color("cf962f")
const SEA := Color("33687c")
const RED := Color("c23a34")
const PINK := Color("e07a88")
const LINEN := Color("f3ead6")
const GLASS := [Color("3f9d8c"), Color("2f7f9c"), Color("8fb95a"), Color("4fae9f")]


## A hut of boards, mended many times. With `lit` at 0 its windows stay dark at night. The door looks along `yaw`. It keeps to the same room as Scenery.cottage.
static func hut(m: MeshKit, p: Vector3, yaw: float, wall: Color, roof: Color, trim: Color, lit := 1.0) -> void:
	var before := m.xf
	m.xf = before * Transform3D(Basis(Vector3.UP, yaw), p)
	var w := 2.6
	var h := 1.9
	m.box(Vector3(0, -0.30, 0), Vector3(w + 0.10, 0.76, 2.30), Color("cfc7b4"), Vector3.ZERO, 0.0)
	var mends := [MUSTARD, BRICK, SEA, LINEN]
	for i in 6:
		var y := 0.25 + i * 0.315
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(0, y, s * 1.09), Vector3(w + 0.03, 0.285, 0.07), m.vary(wall, 0.045), Vector3(0, 0, m.rng.randf_range(-0.008, 0.008)), 0.008)
			m.box(Vector3(s * (w * 0.5 + 0.0), y, 0), Vector3(0.07, 0.285, 2.18), m.vary(wall, 0.045), Vector3(m.rng.randf_range(-0.008, 0.008), 0, 0), 0.008)
	for i in 5:  # Boards from other places.
		var s := -1.0 if i % 2 else 1.0
		var c: Color = m.vary(mends[(i + m.rng.randi() % 2) % 4].lerp(wall, 0.22), 0.04)
		var y := 0.25 + 0.315 * (m.rng.randi() % 6)
		if i < 3:
			m.box(Vector3(s * (w * 0.5 + 0.045), y, m.rng.randf_range(-0.5, 0.5)), Vector3(0.05, 0.27, m.rng.randf_range(0.6, 1.0)), c, Vector3(m.rng.randf_range(-0.08, 0.08), 0, 0))
		else:
			m.box(Vector3(-0.72, 0.25 + 1.575 * (i % 2), s * 1.14), Vector3(m.rng.randf_range(0.7, 1.0), 0.27, 0.05), c, Vector3(0, 0, m.rng.randf_range(-0.06, 0.06)))
	# The roof: courses of clay tiles, each over the one below, with a few of another colour.
	var slope := atan2(1.28, 1.32)
	for s: float in [-1.0, 1.0]:
		m.quad(Vector3(s * w * 0.5, h - 0.05, -1.08), Vector3(s * w * 0.5, h - 0.05, 1.08), Vector3(s * w * 0.5, h + 1.04, 0.02), Vector3(s * w * 0.5, h + 1.04, -0.02), wall.darkened(0.08), Vector3(0, h, 0))
		for i in 5:
			var t := (i + 0.42) / 5.0
			var x := -w * 0.5 - 0.22
			while x < w * 0.5 + 0.15:
				var wide := minf(m.rng.randf_range(0.55, 0.95), w * 0.5 + 0.22 - x)
				var c: Color = roof if m.rng.randf() > 0.16 else mends[m.rng.randi() % 4].lerp(roof, 0.25)
				m.box(Vector3(x + wide * 0.5, h + lerpf(-0.13, 1.15, t) + 0.045, s * 1.32 * (1.0 - t)), Vector3(wide - 0.02, 0.075, 0.47), m.vary(c, 0.05), Vector3(s * (slope - 0.09), 0, 0), 0.012)
				x += wide
	m.tube([Vector3(-w * 0.5 - 0.24, h + 1.19, 0), Vector3(0, h + 1.17, 0), Vector3(w * 0.5 + 0.24, h + 1.20, 0)], [0.09, 0.085, 0.09], roof.darkened(0.12), 6, 2)
	m.tube([Vector3(w * 0.28, h + 0.5, -0.42), Vector3(w * 0.28 + 0.03, h + 1.2, -0.42), Vector3(w * 0.28 - 0.03, h + 1.62, -0.40)], [0.17, 0.15, 0.17], CLAY.lightened(0.12), 8, 3)
	m.tube([Vector3(w * 0.28 - 0.03, h + 1.60, -0.40), Vector3(w * 0.28 - 0.03, h + 1.72, -0.40)], [0.12, 0.10], Color("3a2c2a"), 7, 1)
	for z: float in [1.15, -1.15]:
		if z > 0.0:
			m.box(Vector3(0.45, 0.62, z), Vector3(0.66, 1.24, 0.08), trim)
			m.box(Vector3(0.45, 0.62, z * 1.035), Vector3(0.50, 1.06, 0.05), trim.lightened(0.10))
			m.ball(Vector3(0.63, 0.60, z * 1.08), 0.035, MUSTARD, 5, 3)
		m.box(Vector3(-0.58, 1.10, z), Vector3(0.62, 0.62, 0.07), LINEN)
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(-0.58 + s * 0.42, 1.10, z * 1.02), Vector3(0.20, 0.64, 0.05), trim, Vector3(0, s * signf(z) * -0.25, 0))
		m.glow = lit
		m.box(Vector3(-0.58, 1.10, z * 1.022), Vector3(0.48, 0.48, 0.05), Color("56707c"), Vector3.ZERO, 0.0)
		m.glow = 0.0
		if z < 0.0:
			continue
		m.stick(Vector3(-0.58, 0.88, z * 1.05), Vector3(-0.58, 1.32, z * 1.05), 0.016, LINEN, 4)
		m.stick(Vector3(-0.80, 1.10, z * 1.05), Vector3(-0.36, 1.10, z * 1.05), 0.016, LINEN, 4)
		m.box(Vector3(-0.58, 0.70, z * 1.10), Vector3(0.78, 0.15, 0.22), CLAY)
		for i in 3:
			geranium(m, Vector3(-0.83 + 0.25 * i, 0.76, z * 1.11), 0.72, [RED, PINK, RED][i], 2)
	m.glow = lit
	m.box(Vector3(w * 0.5 + 0.045, 1.10, 0), Vector3(0.05, 0.46, 0.46), Color("56707c"), Vector3.ZERO, 0.0)
	m.box(Vector3(-w * 0.5 - 0.045, 1.10, 0), Vector3(0.05, 0.46, 0.46), Color("56707c"), Vector3.ZERO, 0.0)
	m.glow = 0.0
	m.xf = before


## What is inside a hut's boards and tiles. It throws the shadow for them, at a fraction of the cost.
static func inside(m: MeshKit, p: Vector3, yaw: float, wall: Color, roof: Color) -> void:
	var before := m.xf
	m.xf = before * Transform3D(Basis(Vector3.UP, yaw), p)
	m.box(Vector3(0, 0.55, 0), Vector3(2.52, 2.7, 2.12), wall.darkened(0.45), Vector3.ZERO, 0.0)
	for s: float in [-1.0, 1.0]:
		m.quad(Vector3(-1.5, 1.74, s * 1.30), Vector3(1.5, 1.74, s * 1.30), Vector3(1.5, 2.99, 0), Vector3(-1.5, 2.99, 0), roof.darkened(0.45), Vector3(0, 9, 0))
	m.xf = before


## One plant of geraniums, standing on `p`. `full` is how many leaves and heads it has.
static func geranium(m: MeshKit, p: Vector3, s: float, c: Color, full := 3) -> void:
	var turn := m.rng.randf() * TAU
	for i in full:
		var a := turn + i * TAU / full
		m.ball(p + Vector3(cos(a) * 0.08, 0.06 + 0.02 * (i % 2), sin(a) * 0.08) * s, Vector3(0.105, 0.05, 0.105) * s, m.vary(Color("3f7f3c"), 0.05), 6, 3)
		a += 0.9
		m.ball(p + Vector3(cos(a) * 0.055, 0.19 + 0.05 * (i % 2), sin(a) * 0.055) * s, Vector3(0.075, 0.06, 0.075) * s, m.vary(c, 0.05), 6, 3)


static func pot(m: MeshKit, p: Vector3, s: float, c: Color, flower: Color) -> void:
	m.tube([p + Vector3(0, -0.02, 0), p + Vector3(0, 0.16, 0) * s, p + Vector3(0, 0.25, 0) * s], [0.11 * s, 0.155 * s, 0.175 * s], c, 9, 2)
	m.tube([p + Vector3(0, 0.23, 0) * s, p + Vector3(0, 0.30, 0) * s], [0.195 * s, 0.195 * s], c.lightened(0.07), 9, 1)
	geranium(m, p + Vector3(0, 0.28, 0) * s, 1.5 * s, flower, 4)


## A beach stone. `how`: 0 plain, 1 rings, 2 a spiral, 3 halves, 4 spots, 5 a fish's scales.
static func pebble(m: MeshKit, p: Vector3, r: float, how: int, base: Color, ink: Color) -> void:
	var before := m.xf
	m.xf = before * Transform3D(Basis(Vector3.UP, m.rng.randf() * TAU), p)
	var small := how == 0
	m.ball(Vector3(0, r * 0.22, 0), Vector3(r, r * 0.42, r * 0.82), base if small else func(_u: float, _v: float, q: Vector3) -> Color:
		var d := Vector2(q.x, q.z / 0.82) / r
		var on := 0.0
		match how:
			1: on = float(fposmod(d.length() * 3.1 + 0.2, 1.0) < 0.45)
			2: on = float(fposmod(d.length() * 2.4 + d.angle() / TAU, 1.0) < 0.42)
			3: on = float(fposmod(d.x * 2.2 + 0.25, 1.0) < 0.45)
			4: on = float(sin(d.x * 9.0) * sin(d.y * 9.0) > 0.35)
			_: on = float(fposmod(d.x * 2.6 + absf(d.y) * 1.1, 1.0) < 0.4)
		return base.lerp(ink, on), 6 if small else 14, 3 if small else 6)
	m.xf = before


static func glass_float(m: MeshKit, p: Vector3, r: float, i: int) -> void:
	var c: Color = GLASS[i % GLASS.size()]
	m.ball(p, r, func(_u: float, v: float, _q: Vector3) -> Color: return c.lightened(0.25 * (1.0 - v)), 9, 6)
	m.tube([p + Vector3(-r, 0, 0) * 1.03, p + Vector3(0, r, 0) * 1.03, p + Vector3(r, 0, 0) * 1.03, p + Vector3(0, -r, 0) * 1.03, p + Vector3(-r, 0, 0) * 1.03], [0.011, 0.011, 0.011, 0.011, 0.011], Color("8a7350"), 3, 10)


## A pole painted in bands.
static func pole(m: MeshKit, foot: Vector3, high: float, c: Color, lamp := false) -> void:
	var tops := ceili(high / 0.42)
	for i in tops:
		m.tube([foot + Vector3(0, i * high / tops, 0), foot + Vector3(0, (i + 1) * high / tops, 0)], [0.075 - 0.002 * i, 0.075 - 0.002 * i], c if i % 2 else LINEN, 7, 1)
	if lamp:
		m.box(foot + Vector3(0, high + 0.03, 0), Vector3(0.20, 0.05, 0.20), c)
		m.box(foot + Vector3(0, high + 0.29, 0), Vector3(0.22, 0.05, 0.22), c)
		m.glow = 1.0
	m.ball(foot + Vector3(0, high + (0.16 if lamp else 0.05), 0), 0.105, Color("ffe2a0") if lamp else c, 8, 5)
	m.glow = 0.0


# --- Washing ------------------------------------------------------------------------------------------------------


## A point on a line hung from `a` to `b`, `sag` lower in the middle.
static func along(a: Vector3, b: Vector3, sag: float, t: float) -> Vector3:
	return a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)


static func rope(m: MeshKit, a: Vector3, b: Vector3, sag: float, from := 0.0, to := 1.0, thick := 0.013) -> void:
	var path := []
	var wide := []
	for i in 5:
		path.append(along(a, b, sag, lerpf(from, to, i / 4.0)))
		wide.append(thick)
	m.tube(path, wide, Color("e6dcc4"), 3, 8 if to - from > 0.5 else 2)


## One thing on the line, its left end at `t`. `about` is [kind, width, length, colour, second colour].
static func hang(m: MeshKit, a: Vector3, b: Vector3, sag: float, t: float, about: Array) -> void:
	var long := a.distance_to(b)
	var wide: float = about[1]
	var down: float = about[2]
	var c: Color = about[3]
	var d: Color = about[4] if about.size() > 4 else LINEN
	var out := (b - a).cross(Vector3.UP).normalized()
	var phase := m.rng.randf() * 6.0
	var at := func(u: float, v: float) -> Vector3:  # u across, v down, both 0 to 1.
		return along(a, b, sag, t + u * wide / long) + Vector3(0, -v * down, 0) + out * (0.045 * sin(u * 8.0 + phase) + 0.03) * v
	var stir := func(v: float) -> float: return 0.002 + v * v * 0.09
	match about[0]:
		"quilt":
			var colors := [c, d, LINEN, MUSTARD, SEA, BRICK]
			for i in 4:
				for j in 4:
					var piece: Color = colors[(i * 2 + j * 3 + i * j) % 6]
					m.surf(1, 1, func(u: float, v: float) -> Vector3: return at.call((i + u) / 4.0, (j + v) / 4.0), m.vary(piece, 0.03), false, false, func(_u: float, v: float) -> float: return stir.call((j + v) / 4.0))
		"stripes":
			var n := 5
			for j in n:
				m.surf(4, 1, func(u: float, v: float) -> Vector3: return at.call(u, (j + v) / n), d if j % 2 else c, false, false, func(_u: float, v: float) -> float: return stir.call((j + v) / n))
		"shirt":
			m.surf(4, 4, func(u: float, v: float) -> Vector3: return at.call(0.24 + 0.52 * u, v), c, false, false, func(_u: float, v: float) -> float: return stir.call(v))
			for s: float in [0.0, 1.0]:
				m.surf(2, 2, func(u: float, v: float) -> Vector3:
					var x := lerpf(0.25, -0.02, v)
					return at.call(x if s == 0.0 else 1.0 - x, 0.02 + v * 0.34 + u * 0.24 * (1.0 - 0.25 * v)), c.darkened(0.06), false, false, func(_u: float, v: float) -> float: return stir.call(0.4 * v))
			m.surf(1, 1, func(u: float, v: float) -> Vector3: return at.call(0.55 + 0.14 * u, 0.30 + 0.16 * v) - out * 0.012, d, false, false, func(_u: float, v: float) -> float: return stir.call(0.30 + 0.16 * v))
		"trousers":
			for s in 2:
				m.surf(2, 4, func(u: float, v: float) -> Vector3: return at.call(lerpf(0.5 * s + 0.02, 0.5 * s + (0.08 if s else 0.0) + 0.02, v) + u * lerpf(0.48, 0.38, v), v), c, false, false, func(_u: float, v: float) -> float: return stir.call(v))
		"flag":
			m.surf(1, 2, func(u: float, v: float) -> Vector3: return at.call(0.5 + (u - 0.5) * (1.0 - v * 0.96), v), c, false, false, func(_u: float, v: float) -> float: return stir.call(v))
		_:
			m.surf(4, 4, func(u: float, v: float) -> Vector3: return at.call(u, v), c, false, false, func(_u: float, v: float) -> float: return stir.call(v))
	if about[0] != "flag":
		for u: float in [0.12, 0.88]:
			var p := along(a, b, sag, t + u * wide / long)
			m.box(p + Vector3(0, 0.0, 0), Vector3(0.022, 0.09, 0.03), Color("c99a5c"), Vector3.ZERO, 0.0)
