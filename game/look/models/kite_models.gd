extends RefCounted
## The big kite over Grass Shoulder, and the swing for two that hangs from it (play/pastimes/kite.gd). Its nose is at +z.

const SPAN := 2.7  ## Metres from the middle to a tip.
const HANGS := 2.3  ## How far the swing hangs under it.
const SEATS := [Vector3(-0.42, -0.36, 0.02), Vector3(0.42, -0.36, 0.02)]
const HANDS := [Vector3(-0.34, 1.16, 0.10), Vector3(0.34, 1.16, 0.10)]  ## On the ropes, in the space of whoever sits there.
const TAILS := [Vector3(-2.3, 0.40, -1.20), Vector3(2.3, 0.40, -1.20)]
const CORAL := Color("e2583e")
const YELLOW := Color("f0b93f")
const TEAL := Color("3f9d9a")
const CREAM := Color("f3ead2")
const PLUM := Color("8c6bb0")
const TIMBER := Color("9a6a42")
const ROPE := Color("e2cfa0")

static var _kept := {}


## `which` is 0 or 1: the second one has its colours the other way round.
static func sail(which: int) -> Mesh:
	return _keep("sail%d" % which, func(m: MeshKit) -> void:
		var tones := [CORAL, YELLOW, TEAL] if which == 0 else [TEAL, CREAM, PLUM]
		var by := SPAN / 4.1
		var at := func(u: float, v: float) -> Vector3:  # u from tip to tip, v from the front edge to the back.
			var x := u * 2.0 - 1.0
			var k := absf(x)
			var front := lerpf(2.3, -1.5, pow(k, 1.15))
			var back := lerpf(-1.0, -2.1, k) + 0.28 * absf(sin(k * PI * 2.5))
			return Vector3(x * 4.1, 0.55 * k + 0.55 * sin(PI * v) * sin(PI * clampf(k + 0.02, 0.0, 1.0)), lerpf(front, back, v)) * by
		m.stuff = "cloth"
		for side: float in [-1.0, 1.0]:  # A patch at a time, so that its colours end in an edge.
			for i in 5:
				for k in 2:
					var patch := func(u: float, v: float) -> Vector3:
						return at.call(0.5 + side * 0.5 * (i + (u if side > 0.0 else 1.0 - u)) / 5.0, 0.06 + (k * 0.5 + v * (0.5 if k == 0 else 0.42)))
					var tone: Color = tones[(i + k * 2) % 3]
					m.surf(4, 4, patch, func(_u: float, _v: float, _p: Vector3) -> Color: return tone, false, true)
			for hem: Array in [[0.0, 0.06], [0.97, 1.0]]:
				var strip := func(u: float, v: float) -> Vector3:
					return at.call(0.5 + side * 0.5 * (u if side > 0.0 else 1.0 - u), lerpf(hem[0], hem[1], v))
				m.surf(14, 1, strip, func(_u: float, _v: float, _p: Vector3) -> Color: return CREAM, false, true)
		m.stuff = "wood"
		for side: float in [-1.0, 1.0]:
			var edge := []
			for i in 8:
				edge.append(at.call(0.5 + side * 0.5 * i / 7.0, 0.0))
			m.tube(edge, [0.045, 0.045, 0.042, 0.04, 0.036, 0.032, 0.028, 0.022], TIMBER, 6, 12)
		m.stick(Vector3(0, 0, 2.3) * by, Vector3(0, 0, -1.1) * by, 0.04, TIMBER, 6)
		m.stick(Vector3(-2.3, 0.62, -0.1) * by, Vector3(2.3, 0.62, -0.1) * by, 0.034, TIMBER, 6))


## A plank with a cushion for each, and its ropes up to the kite.
static func swing(which: int) -> Mesh:
	return _keep("swing%d" % which, func(m: MeshKit) -> void:
		m.stuff = "wood"
		m.box(Vector3.ZERO, Vector3(1.75, 0.09, 0.50), Color("c4925e"))
		for s: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				m.stick(Vector3(s * 0.84, 0.03, z * 0.2), Vector3(s * 0.62, HANGS + 0.18, z * 0.5), 0.022, ROPE, 5)
		m.stick(Vector3(0, 0.03, -0.2), Vector3(0, HANGS, -0.45), 0.022, ROPE, 5)
		m.stuff = "cloth"
		m.box(Vector3(-0.42, 0.08, 0), Vector3(0.66, 0.10, 0.46), CORAL if which == 0 else PLUM)
		m.box(Vector3(0.42, 0.08, 0), Vector3(0.66, 0.10, 0.46), TEAL if which == 0 else YELLOW))


## One bow of its tails.
static func bow() -> Mesh:
	return _keep("bow", func(m: MeshKit) -> void:
		m.stuff = "cloth"
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(s * 0.07, 0, 0), Vector3(0.11, 0.015, 0.11), Color.WHITE)
		m.box(Vector3.ZERO, Vector3(0.05, 0.03, 0.05), Color.WHITE))


static func bow_colour(i: int) -> Color:
	return [CORAL, YELLOW, TEAL, CREAM, PLUM][i % 5]


## A seed under its parachute. White, to be coloured.
static func seed_puff() -> Mesh:
	return _keep("seed", func(m: MeshKit) -> void:
		m.stuff = "cloth"
		for i in 9:
			var a := TAU * i / 9.0
			var out := Vector3(cos(a) * 0.19, 0.17 + 0.04 * (i % 2), sin(a) * 0.19)
			m.stick(Vector3(0, 0.02, 0), out, 0.010, Color("fffaf0"), 3)
			m.ball(out, 0.060, Color.WHITE, 4, 3)
		m.ball(Vector3(0, 0.20, 0), 0.085, Color.WHITE, 6, 4)
		m.stick(Vector3(0, 0.02, 0), Vector3(0, -0.13, 0), 0.008, Color("fffaf0"), 3)
		m.ball(Vector3(0, -0.15, 0), 0.042, Color("8a5a34"), 6, 4))


## The same lying in the basket, where nobody sees more of it than this.
static func seed_lying() -> Mesh:
	return _keep("lying", func(m: MeshKit) -> void:
		m.stuff = "cloth"
		m.ball(Vector3.ZERO, 0.075, Color.WHITE, 6, 4)
		m.ball(Vector3(0.05, 0.05, 0.02), 0.045, Color("fffaf0"), 5, 3))


## What they are caught in, at the end of the swing. Its rim is at 0.
static func basket() -> Mesh:
	return _keep("basket", func(m: MeshKit) -> void:
		m.stuff = "straw"
		m.tube([Vector3(0, -0.34, 0), Vector3(0, -0.30, 0), Vector3(0, -0.12, 0), Vector3(0, 0.0, 0)], [0.13, 0.19, 0.23, 0.25], Color("c89a5a"), 14, 6)
		m.stuff = "wood"
		for i in 2:
			m.stick(Vector3(-0.22 + 0.44 * i, 0, 0), Vector3(0, 0.42, 0), 0.013, ROPE, 4))


## One that took root on somebody's hat.
static func hat_flower() -> Mesh:
	return _keep("hat", func(m: MeshKit) -> void:
		m.stuff = "cloth"
		m.stick(Vector3.ZERO, Vector3(0.02, 0.20, 0), 0.014, Color("6f9f58"), 5)
		for i in 7:
			var a := TAU * i / 7.0
			m.ball(Vector3(0.02 + cos(a) * 0.075, 0.22, sin(a) * 0.075), 0.045, Color("ff8fb0"), 6, 4)
		m.ball(Vector3(0.02, 0.24, 0), 0.045, Color("f2c94a"), 7, 5))


## A line one metre long, from where it is put towards +z.
static func line() -> Mesh:
	return _keep("line", func(m: MeshKit) -> void:
		m.stuff = "wood"
		m.stick(Vector3.ZERO, Vector3(0, 0, 1), 0.018, ROPE, 5))


## What stands on the grass below: a post with a small kite of the same kind on it.
static func sign_() -> Mesh:
	return _keep("sign", func(m: MeshKit) -> void:
		m.stuff = "wood"
		m.stick(Vector3(0, -0.2, 0), Vector3(0.03, 1.35, 0), 0.055, TIMBER, 7)
		m.ball(Vector3(0.03, 1.37, 0), 0.075, Color("e9a23c"), 9, 6)
		m.stuff = "cloth"
		m.xf = Transform3D(Basis(Vector3.RIGHT, -1.15).scaled(Vector3.ONE * 0.36), Vector3(0.03, 1.55, 0.16))
		for s: float in [-1.0, 1.0]:
			for k in 3:
				var a := Vector3(s * (k / 3.0) * 2.2, 0, lerpf(1.5, -1.0, k / 3.0))
				var b := Vector3(s * ((k + 1) / 3.0) * 2.2, 0, lerpf(1.5, -1.0, (k + 1) / 3.0))
				var mid := (a + b) * 0.5 + Vector3(0, 0, -0.65)
				m.box(mid, Vector3(0.78, 0.07, 1.25 - 0.12 * k), [CORAL, YELLOW, TEAL][k], Vector3(0, s * 0.35, 0))
		m.xf = Transform3D()
		for i in 5:
			m.box(Vector3(0.03 + 0.05 * sin(i * 1.6), 1.20 - 0.17 * i, 0.10), Vector3(0.16, 0.06, 0.02), bow_colour(i), Vector3(0, 0, 0.6 * sin(i * 2.0))))


static func _keep(key: String, draw: Callable) -> Mesh:
	if not _kept.has(key):
		var m := MeshKit.new(21)
		draw.call(m)
		_kept[key] = m.mesh()
	return _kept[key]
