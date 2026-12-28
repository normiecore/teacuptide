class_name IceModels
extends RefCounted
## The iceberg, whoever lives on it, and what the cold does at home. Each is drawn round its own middle at sea level.

const SNOW := Color("f4f8f6")
const ICE := Color("bfe0e6")
const DEEP := Color("5fa9c0")
## The tall pieces: where each stands from the peak, how wide, how high and which way round.
const TALL := [[Vector3.ZERO, 1.75, 5.4, 0.0], [Vector3(0.35, 0, 2.3), 1.1, 3.3, 0.9], [Vector3(1.3, 0, 3.9), 0.95, 2.1, 1.9], [Vector3(1.35, 0, -2.4), 0.95, 2.4, 0.4]]
const RINGS := [[1.0, -1.2], [1.0, 0.25], [0.78, 0.62], [0.30, 0.93], [0.0, 1.0]]  ## Up a tall piece: how wide it still is, and how high that is.

static var _made := {}


static func _keep(id: String, draw: Callable) -> ArrayMesh:
	if not _made.has(id):
		var m := MeshKit.new(hash(id) % 1000)
		draw.call(m)
		_made[id] = m.mesh()
	return _made[id]


## A flat floe to walk on, `half` metres each way, with a tall piece behind it at `peak`.
static func floe(half: Vector2, top: float, peak: Vector3) -> ArrayMesh:
	return _keep("floe", func(m: MeshKit) -> void:
		m.glow = -1.75
		m.surf(44, 14, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var x := cos(a)
			var z := sin(a)
			var k := pow(pow(absf(x), 4.0) + pow(absf(z), 4.0), -0.25) * (1.0 + 0.035 * sin(a * 5.0) + 0.025 * sin(a * 11.0 + 1.0))
			var e := Vector2(x * half.x, z * half.y) * k
			if v < 0.5:
				return Vector3(e.x * v * 2.0, top - 0.04 * pow(v * 2.0, 6.0), e.y * v * 2.0)
			var t := (v - 0.5) * 2.0
			var out := 1.0 + 0.05 * sin(t * PI) + 0.10 * smoothstep(0.35, 0.6, t) - 0.25 * smoothstep(0.7, 1.0, t)
			return Vector3(e.x * out, top - 0.04 - (top + 1.5) * t, e.y * out),
			func(u: float, v: float, p: Vector3) -> Color:
				if v <= 0.54:
					return m.vary(SNOW.lerp(ICE, 0.25 + 0.25 * sin(p.x * 1.7 + sin(p.z * 1.3) * 2.0)), 0.012)
				return ICE.lerp(DEEP, smoothstep(top, -0.6, p.y)).lightened(0.07 * sin(u * TAU * 13.0)), true)
		m.glow = 0.0
		# Tall pieces that lean together, cut in flat sides so that they catch the light.
		for each: Array in TALL:
			_shard(m, peak + each[0], each[1], each[2], each[3])
		# Small lumps that have come off it.
		for p: Vector3 in [Vector3(half.x * 0.62, top, -half.y * 1.0), Vector3(-half.x * 0.05, top, -half.y * 1.0)]:
			_shard(m, p - Vector3(0, 0.25, 0), 0.30, 0.62, p.x))


## How wide a tall piece still is at this height, from its middle, or 0 above its point.
static func width_at(piece: Array, y: float) -> float:
	for r in range(1, RINGS.size()):
		var low: float = RINGS[r - 1][1] * piece[2] if r > 1 else -1.2
		var high: float = RINGS[r][1] * piece[2]
		if y <= high:
			return lerpf(RINGS[r - 1][0], RINGS[r][0], clampf((y - low) / (high - low), 0.0, 1.0)) * piece[1]
	return 0.0


static func _shard(m: MeshKit, at: Vector3, wide: float, high: float, turn: float) -> void:
	var sides := 6
	var point := func(i: int, r: int) -> Vector3:
		var a := turn + i * TAU / sides + 0.25 * sin(i * 2.3 + turn)
		var w: float = RINGS[r][0] * wide * (1.0 + 0.16 * sin(i * 1.9 + r + turn))
		var y: float = RINGS[r][1] * high if r > 0 else -1.2
		return at + Vector3(cos(a) * w + 0.16 * maxf(y, 0.0), y + (0.10 * high * sin(i * 2.7 + turn) if r in [2, 3] else 0.0), sin(a) * w)
	for r in RINGS.size() - 1:
		for i in sides:
			var y: float = RINGS[r + 1][1]
			var color := DEEP.lerp(ICE, smoothstep(-0.3, 0.45, y)).lerp(SNOW, smoothstep(0.55, 1.0, y) * 0.9)
			m.quad(point.call(i, r), point.call(i + 1 if i < sides - 1 else 0, r), point.call(i + 1 if i < sides - 1 else 0, r + 1), point.call(i, r + 1), m.vary(color, 0.03), at + Vector3(0, high * 0.3, 0))


## A small seal lying along +x, with its head as a separate part so that it can look round.
static func seal_body() -> ArrayMesh:
	return _keep("seal", func(m: MeshKit) -> void:
		var coat := func(_u: float, _v: float, p: Vector3) -> Color: return Color("8d99a3").lerp(Color("e4e6e2"), 1.0 - smoothstep(0.02, 0.30, p.y)) if sin(p.x * 21.0) * sin(p.z * 23.0 + p.y * 17.0) < 0.62 else Color("66727e")
		m.tube([Vector3(-0.72, 0.09, 0), Vector3(-0.40, 0.16, 0), Vector3(0.0, 0.235, 0), Vector3(0.36, 0.245, 0), Vector3(0.58, 0.26, 0)], [0.05, 0.15, 0.245, 0.235, 0.15], coat, 16, 14)
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(-0.83, 0.07, s * 0.075), Vector3(0.14, 0.03, 0.07), Color("66727e"), 9, 5)
			m.ball(Vector3(0.26, 0.07, s * 0.25), Vector3(0.09, 0.035, 0.14), Color("66727e"), 9, 5))


static func seal_head() -> ArrayMesh:
	return _keep("seal_head", func(m: MeshKit) -> void:
		m.glow = -2.62
		m.ball(Vector3(0.06, 0.05, 0), Vector3(0.20, 0.175, 0.185), Color("97a3ac"), 16, 11)
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(0.215, 0.0, s * 0.05), Vector3(0.075, 0.06, 0.065), Color("e4e6e2"), 10, 7)
			m.ball(Vector3(0.185, 0.095, s * 0.105), Vector3(0.036, 0.046, 0.036), Color("231f2a"), 9, 7)
			m.ball(Vector3(0.213, 0.113, s * 0.098), 0.012, Color(1.3, 1.3, 1.25), 5, 4)
			for k in 2:
				m.stick(Vector3(0.24, 0.0, s * 0.09), Vector3(0.23, -0.02 + 0.03 * k, s * 0.21), 0.0045, Color("f4f0e6"), 3)
		m.ball(Vector3(0.285, 0.032, 0), Vector3(0.026, 0.022, 0.032), Color("2b2430"), 8, 5))


## Pebbles in a ring, carried here one at a time. One lies to the side, still being thought about.
static func pebble_ring() -> ArrayMesh:
	return _keep("pebble_ring", func(m: MeshKit) -> void:
		m.stuff = "stone"
		for i in 26:
			var row := i % 2
			var a := i * TAU / 26.0
			var r := 0.30 + 0.05 * row + 0.015 * sin(i * 2.7)
			m.ball(Vector3(cos(a) * r, 0.025 + 0.035 * (1 - row), sin(a) * r), Vector3(0.045, 0.032, 0.038) * (0.85 + 0.3 * absf(sin(i * 1.7))), m.vary([Color("6f7880"), Color("a59c90"), Color("8b6f64")][i % 3], 0.05), 6, 4)
		m.ball(Vector3(0.52, 0.025, 0.12), Vector3(0.05, 0.036, 0.042), Color("5f8f8c"), 8, 5)
		m.stuff = "")


## A chair cut out of ice, low enough for a penguin, facing +z. It has begun to melt.
static func chair() -> ArrayMesh:
	return _keep("ice_chair", func(m: MeshKit) -> void:
		m.ball(Vector3(0.03, 0.004, 0.06), Vector3(0.46, 0.008, 0.40), Color("7fc3d6"), 18, 4)  # What has melted of it.
		m.ball(Vector3(0.40, 0.004, 0.30), Vector3(0.15, 0.007, 0.12), Color("7fc3d6"), 12, 4)
		m.glow = -1.75
		m.box(Vector3(0, 0.11, 0.0), Vector3(0.46, 0.22, 0.42), ICE, Vector3(0, 0.03, 0), 0.02)
		m.box(Vector3(0, 0.40, -0.19), Vector3(0.44, 0.52, 0.10), ICE.lerp(SNOW, 0.35), Vector3(-0.12, 0.03, 0), 0.02)
		m.ball(Vector3(0, 0.66, -0.23), Vector3(0.21, 0.07, 0.06), SNOW, 12, 6)
		for side: float in [-1.0, 1.0]:
			m.box(Vector3(side * 0.25, 0.20, 0.0), Vector3(0.10, 0.40, 0.42), ICE.lerp(DEEP, 0.18), Vector3(0, 0.03, 0), 0.02)
		m.glow = 0.0)


## A pack of cards, for the arm of the chair. The top one isn't quite straight.
static func cards() -> ArrayMesh:
	return _keep("cards", func(m: MeshKit) -> void:
		m.box(Vector3(0, 0.02, 0), Vector3(0.075, 0.04, 0.11), Color("f3ead6"), Vector3.ZERO, 0.0)
		m.box(Vector3(0.006, 0.043, 0.004), Vector3(0.075, 0.006, 0.11), Color("b23a32"), Vector3(0, 0.3, 0), 0.0))


## Frost on the edge of a lawn: the grass is white at its tips, here thickly and there hardly at all.
## `edge` gives a point of the outline, by its angle and how far out, and `bare` says where there is none.
static func frost(m: MeshKit, edge: Callable, top: float, bare: Callable) -> void:
	var many := 90
	for i in many:
		var a := i / float(many) * TAU
		var thick := 0.5 + 0.5 * sin(a * 5.0 + 1.3) * sin(a * 3.0 + top)
		for j in roundi(thick * 5.0):
			var on: Vector2 = edge.call(a + m.rng.randf_range(-0.03, 0.03), m.rng.randf_range(0.90, 1.0))
			if bare.call(on):
				continue
			var out: Vector2 = (edge.call(a, 1.0) - edge.call(a, 0.5)).normalized()
			m.blade(Vector3(on.x, top - 0.04, on.y), Vector3(out.x * 0.10 + m.rng.randf_range(-0.06, 0.06), m.rng.randf_range(0.10, 0.20), out.y * 0.10 + m.rng.randf_range(-0.06, 0.06)),
					0.045, HomeKit.DEEP, HomeKit.DEEP.lerp(SNOW, m.rng.randf_range(0.6, 0.9)), 0.15, 0.02)


## The request stop: a post in a ring of stones, with a round sign that has a piece of ice on it. It stands on the ground.
static func stop_post(m: MeshKit) -> void:
	m.stuff = "wood"
	m.stick(Vector3(0, -0.1, 0), Vector3(0.015, 1.62, 0), 0.048, Color("a58a68"), 9)
	m.stuff = "stone"
	for i in 6:
		var a := i * TAU / 6.0 + 0.3
		m.ball(Vector3(cos(a) * 0.15, 0.03, sin(a) * 0.15), Vector3(0.085, 0.065, 0.075), m.vary(Color("9aa0a4"), 0.05), 8, 5)
	m.stuff = ""
	var front := Vector3(0.015, 1.52, 0.055)
	m.ball(front, Vector3(0.235, 0.235, 0.022), Color("fff4dc"), 22, 6)  # A cream rim, and blue glaze inside it.
	m.ball(front + Vector3(0, 0, 0.012), Vector3(0.200, 0.200, 0.018), Color("2f6f8d"), 22, 6)
	for p: Array in [[-0.055, 0.00, 0.075, 0.125], [0.045, -0.02, 0.070, 0.075]]:  # Two peaks and the sea under them.
		var foot := front + Vector3(p[0], -0.055, 0.032)
		m.quad(foot + Vector3(-p[2], 0, 0), foot + Vector3(p[2], 0, 0), foot + Vector3(p[1] + 0.012, p[3], 0), foot + Vector3(p[1] - 0.012, p[3], 0), SNOW, front - Vector3(0, 0, 0.2))
	m.stick(front + Vector3(-0.13, -0.085, 0.030), front + Vector3(0.13, -0.085, 0.030), 0.011, Color("bfe0e6"), 5)


## Its flag, on an arm that turns round its own beginning. Drawn as it is when it is up.
static func stop_flag(m: MeshKit) -> void:
	m.stuff = "brass"
	m.ball(Vector3.ZERO, Vector3(0.035, 0.035, 0.03), Color("c79a4b"), 9, 6)
	m.stuff = "wood"
	m.stick(Vector3.ZERO, Vector3(0.10, 0.98, 0.0), 0.016, Color("8a6a4c"), 6)
	m.stuff = "cloth"
	m.surf(8, 5, func(u: float, v: float) -> Vector3:
		var foot := Vector3(0.062 + 0.036 * v, 0.62 + 0.34 * v, 0)
		return foot + Vector3(u * 0.44, -0.02 * u, 0.045 * sin(u * 5.0 + v * 0.8) * u),
		func(u: float, v: float, _p: Vector3) -> Color: return Color("f6eedb") if absf(v - 0.5) < 0.17 and u > 0.06 and u < 0.94 else Color("d9583f"), false, false)
	m.stuff = ""


## A hanging curtain of light for the back of the night sky, all the way round it. UV is how far round and how high.
static func lights() -> ArrayMesh:
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var order := PackedInt32Array()
	var n := 72
	for i in n + 1:
		for j in 2:
			at.append(Vector3(sin(i / float(n) * TAU), j, cos(i / float(n) * TAU)))
			uv.append(Vector2(i / float(n), j))
		if i < n:
			order.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = at
	parts[Mesh.ARRAY_TEX_UV] = uv
	parts[Mesh.ARRAY_INDEX] = order
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return out


## Everything a build needs an improved copy of. For tests/collect.gd.
static func make_all() -> void:
	seal_body()
	seal_head()
	pebble_ring()
	chair()
	cards()
