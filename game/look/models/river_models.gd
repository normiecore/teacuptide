class_name RiverModels
extends RefCounted
## What belongs to River Mouth: broad trees hung with moss, mangroves on their stilts, reeds, tarred posts and the woven
## fence of an old fish trap.

const TAR := Color("3b332f")
const ROPE := Color("c9a567")


## A leaning old tree with a wide, layered crown over `p + lean`, and moss hanging from it.
static func river_tree(m: MeshKit, p: Vector3, lean: Vector3, s: float) -> void:
	var bark := Color("6b5442")
	var fork := p + lean * Vector3(0.55, 0.52, 0.55)
	var moss := func(_u: float, v: float, _q: Vector3) -> Color: return bark.lerp(Color("6f8f3f"), smoothstep(0.75, 0.1, v) * 0.75)
	m.tube([p - Vector3(0, 0.3, 0), p + lean * Vector3(0.12, 0.10, 0.12), fork], [0.42 * s, 0.24 * s, 0.17 * s], moss, 6, 4)
	for i in 5:  # Roots like the fins of a fish.
		var a := i * TAU / 5.0 + 0.4
		var out := Vector3(cos(a), 0, sin(a))
		m.tube([p + Vector3(0, 0.55, 0) * s, p + (out * 0.32 + Vector3(0, 0.16, 0)) * s, p + (out * 0.62 - Vector3(0, 0.14, 0)) * s], [0.12 * s, 0.10 * s, 0.05 * s], moss, 3, 2)
	var top := p + lean
	var c := m.vary(Color("2c6a45"), 0.03)
	var from := m.rng.randf() * TAU
	for i in 9:  # Five boughs with a pad of leaves on each, and four pads piled over the middle.
		var high := i >= 5
		var a := from + i * TAU / (4.0 if high else 5.0) + 0.5 * float(high)
		var out := Vector3(cos(a), 0, sin(a)) * (0.50 if high else 1.12 + 0.18 * sin(i * 2.6))
		var at := top + (out + Vector3(0, 0.50 + 0.14 * sin(i * 2.0) if high else 0.20 * sin(i * 2.2), 0)) * s
		if not high:
			m.tube([fork, fork.lerp(at, 0.55) + Vector3(0, 0.12, 0), at], [0.12 * s, 0.085 * s, 0.05 * s], bark, 3, 2)
		_leaves(m, at, Vector3(0.70, 0.40, 0.66) * s, c.lerp(Color("86ad4a"), 0.13 * (i % 3) + 0.18 * float(high)), Color("1d4a38"), 16 if high else 20)
		for j in 2 if not high else 0:
			var b := a + (j - 0.5) * 1.1
			var hang := at + Vector3(cos(b) * 0.52, -0.20, sin(b) * 0.50) * s
			m.surf(1, 3, func(u: float, v: float) -> Vector3:
				return hang + Vector3((u - 0.5) * 0.13 * (1.0 - v * 0.8) + 0.03 * sin(v * 7.0 + j), -v * (0.55 + 0.25 * sin(i * 3.0 + j)), 0.02 * sin(v * 5.0)) * s,
				Color("8f9460"), false, false, func(_u: float, v: float) -> float: return 0.002 + v * v * 0.09)


## A pad of leaves: a plain dark cushion (few enough sides that smoothing leaves it alone) under a loose coat of single leaves that hides its shape.
static func _leaves(m: MeshKit, at: Vector3, half: Vector3, c: Color, under: Color, count: int) -> void:
	m.ball(at - Vector3(0, half.y * 0.12, 0), half * Vector3(0.84, 0.80, 0.84), func(_u: float, v: float, _q: Vector3) -> Color: return c.darkened(0.12).lerp(under, smoothstep(0.35, 0.8, v)), 5, 3, 0.10)
	for i in count:
		var a := i * 2.4 + at.x
		var up := 0.92 - 1.25 * float(i) / count
		var d := Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up))
		m.blade(at + d * half * 0.70, (Vector3(d.x, 0.10 + up * 0.35, d.z)).normalized() * half.x * m.rng.randf_range(0.48, 0.66), half.x * 0.17, c.darkened(0.10), c.lerp(Color("c6d66e"), 0.25 + 0.25 * up), 0.10, 0.03)


## A mangrove standing on arched roots, in water or at its edge. `bough` is where one long bare branch ends, from its foot.
static func mangrove(m: MeshKit, p: Vector3, s: float, bough := Vector3.ZERO) -> void:
	var bark := Color("7c6653")
	var fork := p + Vector3(0, 1.0, 0) * s
	var from := m.rng.randf() * TAU
	for i in 6:
		var a := from + i * TAU / 6.0
		var far := 0.62 + 0.30 * float(i % 3) / 2.0
		var out := Vector3(cos(a), 0, sin(a))
		m.tube([fork + Vector3(0, 0.05 + 0.10 * (i % 3), 0) * s, fork + (out * far * 0.62 + Vector3(0, -0.12, 0)) * s, p + (out * far + Vector3(0, 0.15, 0)) * s, Vector3(p.x + out.x * far * 1.08 * s, minf(p.y - 0.2, -0.6), p.z + out.z * far * 1.08 * s)],
				[0.075 * s, 0.055 * s, 0.045 * s, 0.035 * s], func(_u: float, _v: float, q: Vector3) -> Color: return bark.lerp(Color("453b34"), smoothstep(0.42, 0.18, q.y)), 3, 3)
	m.tube([fork - Vector3(0, 0.1, 0), fork + Vector3(0.12, 0.6, 0.08) * s, fork + Vector3(0, 1.25, 0) * s], [0.14 * s, 0.10 * s, 0.07 * s], bark, 5, 3)
	if bough != Vector3.ZERO:
		m.tube([fork + Vector3(0.06, 0.35, 0) * s, fork.lerp(p + bough, 0.55) + Vector3(0, 0.18, 0), p + bough], [0.075 * s, 0.05 * s, 0.022 * s], bark, 4, 4)
	for i in 5:
		var a := from + i * 2.4
		_leaves(m, fork + Vector3(cos(a) * 0.58 * float(i > 0), 1.38 + 0.18 * sin(i * 2.0) + 0.22 * float(i == 0), sin(a) * 0.58 * float(i > 0)) * s, Vector3(0.56, 0.32, 0.52) * s,
				m.vary(Color("4c8248").lerp(Color("94a64c"), 0.12 * i), 0.03), Color("28503a"), 15)


## Reeds, some with brown heads.
static func reeds(m: MeshKit, p: Vector3, high: float, count := 9) -> void:
	for i in count:
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		m.blade(p + out * 0.055 * sqrt(i), (Vector3.UP + out * m.rng.randf_range(0.04, 0.26)) * high * m.rng.randf_range(0.65, 1.0), 0.028, m.vary(Color("3f7040")), Color("b9c46a"), 0.25, 0.07)
	for i in 1 if high > 0.7 else 0:
		var a := i * 2.8 + high * 9.0
		var top := p + Vector3(cos(a) * 0.12, high * (0.88 + 0.12 * i), sin(a) * 0.12)
		# Seen from where somebody stands: a round stalk right up to the head, and its thin end on top.
		m.tube([p, top, top + Vector3(0, 0.20, 0)], [0.013, 0.010, 0.006], Color("7a8a4a"), 4, 2)
		var head := []  # Upright, and nearly as wide at the top: birds and dragonflies sit on it (SEATS in world/dress).
		for h: float in [-0.12, -0.105, -0.05, 0.06, 0.11, 0.12]:
			head.append(top + Vector3(0, h, 0))
		m.tube(head, [0.008, 0.024, 0.028, 0.028, 0.025, 0.008], Color("6e3f26"), 7, 5)


static func lily(m: MeshKit, p: Vector3, r: float, flower: bool) -> void:
	var c := m.vary(Color("4f8a45"), 0.05)
	var turn := m.rng.randf() * TAU
	m.surf(10, 1, func(u: float, v: float) -> Vector3:
		var a := turn + lerpf(0.16, TAU - 0.16, u)
		return p + Vector3(cos(a) * v, 0.03 + 0.10 * v * v * v, sin(a) * v) * r, func(_u: float, v: float, _q: Vector3) -> Color: return c.lerp(Color("a8bd58"), 0.6 * float(v > 0.9) * 0.6), false, false)
	if flower:
		for ring in 2:
			for i in 7:
				var a := i * TAU / 7.0 + ring * 0.45
				m.blade(p + Vector3(0, 0.05, 0), Vector3(cos(a), 0.55 + 0.7 * ring, sin(a)) * r * 0.42, r * 0.13, Color("f4d9a0"), Color("fff3d8"), 0.0, 0.0)
		m.ball(p + Vector3(0, 0.10, 0), r * 0.11, Color("e8a13a"), 5, 4)


## A tarred pile, worn pale on top, with rope wound round it where a boat was tied. `loose` leaves an end hanging.
static func pile(m: MeshKit, p: Vector3, high: float, thick := 0.12, rope := false, loose := false) -> void:
	var foot := Vector3(p.x, minf(p.y, 0.0) - 0.8, p.z)
	var top := Vector3(p.x + m.rng.randf_range(-0.07, 0.07), p.y + high, p.z + m.rng.randf_range(-0.07, 0.07))
	m.tube([foot, top], [thick * 1.08, thick], func(_u: float, _v: float, q: Vector3) -> Color:
		return TAR.lerp(Color("5f6f45"), 0.6 * smoothstep(0.35, 0.05, q.y)).lerp(Color("8f8069"), smoothstep(top.y - 0.10, top.y, q.y)), 6, 3)
	if not rope:
		return
	for i in 3:
		var ring := []
		for j in 7:
			ring.append(Vector3(top.x + cos(j * TAU / 6.0) * thick * 1.14, top.y - 0.24 - i * 0.055 + 0.012 * sin(j * 2.0), top.z + sin(j * TAU / 6.0) * thick * 1.14))
		m.tube(ring, [0.028, 0.028, 0.028, 0.028, 0.028, 0.028, 0.028], m.vary(ROPE, 0.03), 4, 7)
	if loose:
		var a := top + Vector3(thick, -0.35, 0.03)
		m.tube([a, a + Vector3(0.09, -0.22, 0.04), a + Vector3(0.05, -0.55, 0.09), a + Vector3(0.12, -0.85, 0.06)], [0.026, 0.024, 0.024, 0.032], ROPE, 4, 6)


## A rope hanging between two points.
static func rope(m: MeshKit, a: Vector3, b: Vector3, sag: float) -> void:
	m.tube([a, a.lerp(b, 0.5) - Vector3(0, sag, 0), b], [0.022, 0.022, 0.022], ROPE, 4, 6)


## Stakes in the shallows with withies woven between them, to lead fish into a corner. Nobody has mended it for years.
static func wattle(m: MeshKit, a: Vector3, b: Vector3, high: float) -> void:
	var long := a.distance_to(b)
	var n := maxi(2, int(long / 0.42))
	var across := (b - a).normalized().cross(Vector3.UP)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		m.tube([Vector3(p.x, -0.6, p.z), Vector3(p.x, high + m.rng.randf_range(0.0, 0.28), p.z)], [0.035, 0.026], m.vary(Color("6f5a45"), 0.04), 5, 1)
	for row in 4:
		var from := m.rng.randf_range(0.0, 0.12) * float(row > 1)
		var to := 1.0 - m.rng.randf_range(0.05, 0.40) * float(row > 1)
		var y := 0.05 + row * (high - 0.10) / 4.0
		var c := m.vary(Color("a5814f"), 0.06)
		m.surf(n * 2, 1, func(u: float, v: float) -> Vector3:
			var t := lerpf(from, to, u)
			return a.lerp(b, t) * Vector3(1, 0, 1) + Vector3(0, y + v * (high - 0.10) / 4.6, 0) + across * 0.045 * cos(t * n * PI) * (1.0 if row % 2 else -1.0),
			func(_u: float, v: float, _q: Vector3) -> Color: return c.darkened(0.30 * (1.0 - v)), false, false)


## A long basket for eels, open at one end.
static func eel_basket(m: MeshKit, p: Vector3, turn: float, tilt: float, s := 1.0) -> void:
	var lie := Basis(Vector3.UP, turn) * Basis(Vector3.FORWARD, tilt)
	m.surf(12, 9, func(u: float, v: float) -> Vector3:
		var r := 0.17 * (0.32 + 0.68 * sin(clampf(v * 1.15 + 0.12, 0, 1) * PI * 0.62)) * (1.0 + 0.05 * float(int(round(v * 9.0)) % 2))
		return p + lie * Vector3((v - 0.5) * 0.85, cos(u * TAU) * r + 0.13, sin(u * TAU) * r) * s,
		func(u: float, v: float, _q: Vector3) -> Color: return Color("b98f55").lerp(Color("6e4c2c"), 0.75 * float((int(round(u * 12.0)) + int(round(v * 9.0))) % 2)), true, false)
