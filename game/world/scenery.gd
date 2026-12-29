class_name Scenery
extends RefCounted
## Trees, rocks, houses and other things that belong to the places, not to the player.

static var _trees := {}


static func tree(area: String) -> ArrayMesh:
	if not _trees.has(area):
		var m := MeshKit.new(4)
		m.keep_shape = true
		match area:
			"beach": palm(m, Vector3.ZERO, 1.2)
			"forest": broadleaf(m, Vector3.ZERO, 1.5)
			_: banksia(m, Vector3.ZERO, 1.2)
		_trees[area] = m.mesh()
	return _trees[area]


static func palm(m: MeshKit, p: Vector3, s: float) -> void:
	var l := m.rng.randf_range(-0.8, 0.8)
	var top := p + Vector3(l, 3.0, 0.4) * s
	m.stuff = "bark"
	m.tube([p, p + Vector3(l * 0.25, 1.5, 0.1) * s, top], [0.17 * s, 0.12 * s, 0.09 * s], Color("a8835c"), 6, 5)
	m.stuff = "frond"
	var c := m.vary(Color("5f9d4c"), 0.05)
	for i in 8:
		var a := i * TAU / 8.0 + l
		var d := Vector3(cos(a), 0, sin(a))
		m.surf(2, 5, func(u: float, v: float) -> Vector3:
			var w := 0.34 * sin(PI * clampf(v * 0.9 + 0.1, 0, 1)) * s
			return top + d * v * 1.7 * s + Vector3(0, 0.55 * sin(v * 2.2) - 1.15 * v * v - absf(u - 0.5) * 0.25, 0) * s \
					+ d.cross(Vector3.UP) * (u - 0.5) * 2.0 * w,
			func(_u: float, v: float, _p: Vector3) -> Color: return c.lerp(Color("c3d873"), v * 0.6), false, false,
			func(_u: float, v: float) -> float: return v * 0.10)
	m.stuff = ""
	for i in 3:
		m.ball(top + Vector3(cos(i * 2.1) * 0.17, -0.14, sin(i * 2.1) * 0.17) * s, 0.13 * s, Color("c98d4a"), 6, 4)
	m.stuff = ""


static func broadleaf(m: MeshKit, p: Vector3, s: float) -> void:
	m.stuff = "bark"
	m.tube([p, p + Vector3(0.1, 2.0, 0) * s], [0.17 * s, 0.1 * s], Color("7a5a45"), 5, 2)
	m.stuff = "leaf_clump"
	var c := m.vary(Color("3f8a55"), 0.05)
	for i in 5:
		var a := i * 2.4
		m.ball(p + Vector3(cos(a) * 0.7, 2.2 + 0.3 * sin(i * 2.0), sin(a) * 0.7) * s, Vector3(0.85, 0.5, 0.8) * s,
				c.lerp(Color("9cc65a"), 0.12 * i), 7, 5, 0.1)
	m.stuff = ""


static func banksia(m: MeshKit, p: Vector3, s: float) -> void:
	m.stuff = "bark"
	m.tube([p, p + Vector3(0.25, 0.7, 0) * s, p + Vector3(0.8, 1.35, 0.1) * s], [0.14 * s, 0.1 * s, 0.06 * s], Color("8a6f5c"), 5, 3)
	m.stuff = "leaf_clump"
	for i in 4:
		m.ball(p + Vector3(0.45 + i * 0.32, 1.35 + 0.16 * sin(i * 2.0), 0.35 * sin(i * 2.6)) * s, Vector3(0.6, 0.36, 0.52) * s,
				m.vary(Color("6d8560"), 0.05), 7, 4, 0.1)
	m.stuff = ""


## Stands in the water on its roots.
static func mangrove(m: MeshKit, p: Vector3, s: float) -> void:
	var fork := p + Vector3(0, 0.9, 0) * s
	m.stuff = "bark"
	for i in 7:
		var a := i * TAU / 7.0 + m.rng.randf() * 0.4
		m.tube([fork + Vector3(0, 0.1, 0), fork + Vector3(cos(a) * 0.45, -0.15, sin(a) * 0.45) * s, p + Vector3(cos(a) * 0.75, -0.7, sin(a) * 0.75) * s],
				[0.07 * s, 0.05 * s, 0.04 * s], Color("7d6a58"), 5, 5)
	m.tube([fork, fork + Vector3(0.15, 0.8, 0.1) * s, fork + Vector3(0, 1.5, 0) * s], [0.12 * s, 0.09 * s, 0.05 * s], Color("8a7462"), 6, 4)
	m.stuff = "leaf_clump"
	for i in 6:
		var a := i * 2.4
		m.ball(fork + Vector3(cos(a) * 0.6, 1.5 + 0.25 * sin(i * 2.0), sin(a) * 0.6) * s, Vector3(0.62, 0.36, 0.58) * s,
				m.vary(Color("5c8a58"), 0.05), 8, 5, 0.1)
	m.stuff = ""


static func fern(m: MeshKit, p: Vector3, s: float) -> void:
	for i in 9:
		var a := i * TAU / 9.0
		m.blade(p, Vector3(cos(a), 0.75, sin(a)) * 0.8 * s, 0.17 * s, Color("3f8450"), m.vary(Color("9ccb62")), 0.25, 0.05)


## A dark trunk with a wide crown of fronds, for damp places.
static func tree_fern(m: MeshKit, p: Vector3, s: float) -> void:
	var l := m.rng.randf_range(-0.25, 0.25)
	var top := p + Vector3(l, 2.3, 0.1) * s
	m.stuff = "bark"
	m.tube([p, p + Vector3(l * 0.3, 1.2, 0) * s, top], [0.17 * s, 0.12 * s, 0.14 * s], Color("54453a"), 7, 5)
	m.stuff = "frond"
	var c := m.vary(Color("2f7a4a"), 0.04)
	for i in 11:
		var a := i * TAU / 11.0 + l
		var d := Vector3(cos(a), 0, sin(a))
		var long := 1.5 if i % 2 else 1.25
		m.surf(2, 6, func(u: float, v: float) -> Vector3:
			var w := 0.27 * sin(PI * clampf(v * 0.85 + 0.12, 0, 1)) * s
			return top + d * v * long * s + Vector3(0, 0.62 * sin(v * 2.4) - 0.75 * v * v - absf(u - 0.5) * 0.12, 0) * s + d.cross(Vector3.UP) * (u - 0.5) * 2.0 * w,
			func(u: float, v: float, _p: Vector3) -> Color: return c.lerp(Color("a5cf6a"), v * 0.55 + 0.25 * float(absf(u - 0.5) < 0.1)), false, false,
			func(_u: float, v: float) -> float: return v * 0.07)
	m.stuff = ""


static func rock(m: MeshKit, p: Vector3, s: float, c := Color("b9a890")) -> void:
	m.stuff = "stone"
	m.ball(p, Vector3(0.6 * s, 0.42 * s, 0.5 * s), m.vary(c), 8, 6, 0.12)
	m.stuff = ""


static func gable(m: MeshKit, p: Vector3, w: float, d: float, h: float, roof: Color, wall: Color) -> void:
	var x := w * 0.5
	var z := d * 0.5
	var e := 0.22
	for s: float in [-1.0, 1.0]:
		m.stuff = "tiles"
		m.quad(p + Vector3(-x - e, -e * 0.6, s * (z + e)), p + Vector3(x + e, -e * 0.6, s * (z + e)), p + Vector3(x + e, h, 0), p + Vector3(-x - e, h, 0), roof, p)
		m.quad(p + Vector3(-x - e, -e * 0.6 - 0.1, s * (z + e)), p + Vector3(x + e, -e * 0.6 - 0.1, s * (z + e)), p + Vector3(x + e, h - 0.1, 0), p + Vector3(-x - e, h - 0.1, 0), roof.darkened(0.3), p + Vector3(0, 9, 0))
		m.stuff = "plaster"
		m.quad(p + Vector3(s * x, 0, -z), p + Vector3(s * x, 0, z), p + Vector3(s * x, h - 0.06, 0.02), p + Vector3(s * x, h - 0.06, -0.02), wall, p)
	m.stuff = ""


## A small house whose door looks along `yaw`. Windows glow at night.
static func cottage(m: MeshKit, p: Vector3, yaw: float, wall: Color, roof: Color, w := 2.6, h := 1.9, lit := 1.0) -> void:
	var before := m.xf
	m.xf = before * Transform3D(Basis(Vector3.UP, yaw), p)
	m.stuff = "plaster"
	m.box(Vector3(0, h * 0.5 - 0.4, 0), Vector3(w, h + 0.8, 2.2), wall)
	gable(m, Vector3(0, h, 0), w, 2.2, 1.15, roof, wall)
	m.stuff = "brick"
	m.box(Vector3(w * 0.28, h + 0.95, -0.35), Vector3(0.36, 0.9, 0.36), wall.darkened(0.18))
	m.stuff = ""
	for z: float in [1.12, -1.12]:
		m.stuff = "boards"
		m.box(Vector3(0.45, 0.6, z), Vector3(0.62, 1.2, 0.06), Color("4f7f86"))
		m.stuff = ""
		m.box(Vector3(-0.62, 1.05, z), Vector3(0.66, 0.62, 0.05), Color("f7efdf"))
		m.glow = lit
		m.box(Vector3(-0.62, 1.05, z * 1.02), Vector3(0.50, 0.46, 0.05), Color("56707c"), Vector3.ZERO, 0.0)
		m.glow = 0.0
		m.box(Vector3(-0.62, 0.68, z * 1.06), Vector3(0.8, 0.12, 0.2), Color("9a7355"))
	m.glow = lit
	m.box(Vector3(w * 0.5 + 0.02, 1.05, 0), Vector3(0.05, 0.5, 0.5), Color("56707c"), Vector3.ZERO, 0.0)
	m.box(Vector3(-w * 0.5 - 0.02, 1.05, 0), Vector3(0.05, 0.5, 0.5), Color("56707c"), Vector3.ZERO, 0.0)
	m.glow = 0.0
	m.xf = before


static func boat(m: MeshKit, p: Vector3, yaw: float, c: Color) -> void:
	var before := m.xf
	m.xf = before * Transform3D(Basis(Vector3.UP, yaw), p)
	# An outside and an inside, a plank's thickness apart.
	for inner in [false, true]:
		var from := m.points.size()
		var first := m.indices.size()
		var thin := 0.90 if inner else 1.0
		m.surf(12, 6, func(u: float, v: float) -> Vector3:
			var ends := absf(u - 0.5) * 2.0
			var w := 0.7 * pow(maxf(0.0, 1.0 - pow(ends, 2.6)), 0.6)
			return Vector3(sin((v - 0.5) * PI) * w * thin, 0.5 - cos((v - 0.5) * PI) * 0.62 * thin + 0.3 * pow(ends, 3.0), (u - 0.5) * 3.2 * lerpf(1.0, thin, 0.4)),
			func(_u: float, v: float, _p: Vector3) -> Color: return Color("f3ead8") if absf(v - 0.5) > 0.36 and not inner else c, false, true)
		if inner:
			for i in range(from, m.normals.size()):
				m.normals[i] = -m.normals[i]
			for i in range(first, m.indices.size(), 3):
				var swap := m.indices[i + 1]
				m.indices[i + 1] = m.indices[i + 2]
				m.indices[i + 2] = swap
	for z: float in [-0.6, 0.5]:
		m.box(Vector3(0, 0.34, z), Vector3(1.1, 0.07, 0.3), Color("a98a66"))
	m.xf = before


## The things lying about, by kind: a material, or "seed".
static func pickup(kind: String) -> MeshKit:
	var m := MeshKit.new(hash(kind) % 100)
	match kind:
		"driftwood":
			m.tube([Vector3(-0.42, 0.07, 0.08), Vector3(0, 0.10, -0.03), Vector3(0.40, 0.08, 0.10)], [0.065, 0.09, 0.05], Color("cbb998"), 7, 6)
			m.tube([Vector3(0.05, 0.12, 0), Vector3(0.18, 0.30, -0.12)], [0.045, 0.02], Color("bfae90"), 5, 2)
			m.tube([Vector3(-0.3, 0.05, -0.18), Vector3(0.25, 0.05, -0.26)], [0.045, 0.035], Color("d6c6a8"), 6, 2)
		"stone":
			m.ball(Vector3(0, 0.09, 0), Vector3(0.22, 0.13, 0.18), Color("a9aaa6"), 9, 6, 0.06)
			m.ball(Vector3(0.22, 0.05, 0.12), Vector3(0.12, 0.08, 0.10), Color("bdbab0"), 8, 5, 0.06)
			m.ball(Vector3(-0.17, 0.05, 0.16), Vector3(0.10, 0.07, 0.09), Color("94989a"), 8, 5)
		"fibre":
			# A dry, golden sheaf tied round the middle, so that it isn't taken for the grass that only grows there.
			m.tuft(Vector3.ZERO, 30, 0.66, Color("c99a3c"), Color("ffe9a0"), 0.042, 0.75)
			var band := []
			var thick := []
			for i in 9:
				thick.append(0.035)
				band.append(Vector3(cos(i * TAU / 8.0) * 0.115, 0.17, sin(i * TAU / 8.0) * 0.115))
			m.tube(band, thick, Color("b4503a"), 5, 12)
		_:
			m.ball(Vector3(0, 0.03, 0), Vector3(0.20, 0.05, 0.18), Color("8a6a50"), 9, 5)
			for i in 5:
				var a := i * TAU / 5.0
				m.blade(Vector3(0, 0.05, 0), Vector3(cos(a), 0.9, sin(a)) * 0.26, 0.07, Color("7db35a"), Color("d6ee9a"), 0.1, 0.03)
			m.ball(Vector3(0, 0.22, 0), Vector3(0.07, 0.09, 0.07), Color("f6d36b"), 7, 5)
	return m
