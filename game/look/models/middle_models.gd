class_name MiddleModels
extends RefCounted
## What stands in the green hollow: a very old fig that has let its roots down all round it, the round door of a
## burrow, holes that were shut long ago, a signpost with nothing on it, and flat stones worn by sitting.

const Pool := preload("res://look/models/pool_models.gd")
const BARK := Color("93806a")
const LEAF := Color("4f9150")
const TURF := Color("7f9552")
const SUNNY := Color("b9c46c")
const EARTH := Color("bd9a72")
const DARK := Color("33231a")
const STONE := Color("d3c5a4")
const MATT := -1.75


# --- The fig ------------------------------------------------------------------------------------------------------------


## The trunk, plaited from many, with roots like low walls. `floor_at` says how high the ground is at x and z.
static func fig_trunk(m: MeshKit, p: Vector3, floor_at: Callable) -> void:
	m.stuff = "bark"
	var fork := p + Vector3(0.05, 2.55, 0.0)
	var shaded := func(_u: float, _v: float, q: Vector3) -> Color:
		return BARK.lerp(Pool.MOSS, 0.55 * smoothstep(1.3, 0.0, q.y - p.y)).darkened(0.10 * sin(q.y * 3.0 + q.x * 5.0))
	m.tube([p - Vector3(0, 0.4, 0), p + Vector3(0, 0.9, 0), fork + Vector3(0, 0.3, 0)], [0.66, 0.46, 0.50], BARK.darkened(0.30), 10, 5)
	for i in 9:
		var a := i * TAU / 9.0
		var turn := 0.55 + 0.2 * sin(i * 2.1)
		var thick := 0.155 + 0.035 * sin(i * 1.7)
		m.tube([p + Vector3(cos(a) * 0.74, -0.3, sin(a) * 0.74), p + Vector3(cos(a + turn * 0.4) * 0.50, 0.75, sin(a + turn * 0.4) * 0.50),
			p + Vector3(cos(a + turn) * 0.44, 1.7, sin(a + turn) * 0.44), fork + Vector3(cos(a + turn * 1.3) * 0.46, 0.35, sin(a + turn * 1.3) * 0.46)],
			[thick * 1.25, thick, thick * 0.9, thick * 0.8], shaded, 6, 7)
	for i in 8:
		var a := i * TAU / 8.0 + 0.25
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var far := 1.05 + 0.25 * sin(i * 2.3)
		var high := 1.05 + 0.25 * sin(i * 1.3 + 1.0)
		var bend := 0.28 * sin(i * 1.9)
		m.surf(4, 7, func(u: float, v: float) -> Vector3:
			var q := p + out * (0.35 + v * far) + side * (bend * v * v + (u - 0.5) * lerpf(0.34, 0.16, v))
			var low: float = floor_at.call(q.x, q.z) - 0.10
			var ridge := lerpf(p.y + high, low + 0.16, pow(v, 0.62))
			var k := 1.0 - absf(u * 2.0 - 1.0)
			return Vector3(q.x, lerpf(low, maxf(ridge, low), 0.0 if k == 0.0 else 0.80 if k < 0.9 else 1.0), q.z),
			func(u: float, v: float, _q: Vector3) -> Color: return BARK.lightened(0.10).lerp(Pool.MOSS, 0.45 * v) if absf(u - 0.5) < 0.1 else BARK.darkened(0.12).lerp(Pool.MOSS, 0.35 * v), false, false)
	m.stuff = ""


## Its limbs, from the fork out. Each is [the way it goes, how far, how high it ends above the fork].
static func fig_limbs(m: MeshKit, p: Vector3, limbs: Array) -> void:
	m.stuff = "bark"
	var fork := p + Vector3(0.05, 2.60, 0.0)
	for l: Array in limbs:
		var out := Vector3(cos(l[0]), 0, sin(l[0]))
		var side := Vector3(-out.z, 0, out.x) * 0.18 * sin(l[0] * 3.0)
		m.tube([fork + out * 0.18 - Vector3(0, 0.25, 0), fork + out * l[1] * 0.38 + side + Vector3(0, l[2] * 0.62, 0), fork + out * l[1] * 0.72 - side + Vector3(0, l[2] * 0.74, 0), fork + out * l[1] + Vector3(0, l[2], 0)],
			[0.27, 0.20, 0.13, 0.05], BARK, 7, 9)
	m.stuff = ""


## Roots let down from a bough: `top` is where one begins and `long` how far it hangs. One that reaches the ground has
## grown stout, and stands there like a post.
static func hanging_root(m: MeshKit, top: Vector3, long: float, lands: bool) -> void:
	m.stuff = "bark"
	var o := m.rng.randf() * TAU
	var thin := 0.022 if not lands else 0.055
	var c := m.vary(BARK.lightened(0.10 if lands else 0.16), 0.03)
	m.tube([top, top + Vector3(0.05 * sin(o), -long * 0.5, 0.05 * cos(o)), top + Vector3(0.03 * cos(o), -long, 0.04 * sin(o))],
		[thin, thin * 0.85, thin * 1.5 if lands else 0.006], c, 5 if lands else 4, 5, func(_u: float, v: float) -> float: return 0.0 if lands else 0.05 * v * v)
	m.stuff = ""


# --- The burrow ---------------------------------------------------------------------------------------------------------


## Lets what is drawn next lie on its back: x stays level, y points out of the bank along `out`, and z points down.
static func _facing(p: Vector3, out: Vector3) -> Transform3D:
	return Transform3D(Basis(out.cross(Vector3.DOWN), out, Vector3.DOWN), p)


## Rings round a middle, seen from the front: each is [how wide, how high, how far out, colour, what it is made of].
static func _rings(m: MeshKit, rings: Array, around: int, uneven := 0.0) -> void:
	var last := rings.size() - 1
	m.stuff_at = func(_u: float, v: float, _q: Vector3) -> String: return rings[roundi(v * last)][4]
	m.surf(around, last, func(u: float, v: float) -> Vector3:
		var r: Array = rings[roundi(v * last)]
		var a := u * TAU
		var k := 1.0 + uneven * (0.6 * sin(a * 3.0 + 1.0) + 0.4 * sin(a * 7.0)) * minf(1.0, r[0])
		return Vector3(cos(a) * r[0] * k, r[2], sin(a) * r[1] * k), func(u: float, v: float, _q: Vector3) -> Color:
			var r: Array = rings[roundi(v * last)]
			return (r[3] as Color).lightened(0.05 + 0.05 * sin(u * TAU * 5.0 + v * 9.0)), true, false)
	m.stuff_at = Callable()


## A round door in a bank. `p` is the middle of the opening on the face of the bank, `out` the way it looks.
static func burrow(m: MeshKit, p: Vector3, out: Vector3, r: float, floor_y: float) -> void:
	var was := m.xf
	m.xf = _facing(p, out)
	m.glow = MATT
	# Turf rolling over a lip of packed earth, and the dark going in. Its back is round, for whoever stands up on the bank.
	_rings(m, [[0.0, 0.0, -2.35, TURF, "grass"], [r * 0.90, r * 0.88, -2.26, TURF, "grass"], [r * 1.60, r * 1.54, -2.00, TURF, "grass"], [r * 2.06, r * 2.00, -1.65, TURF, "grass"], [r * 2.28, r * 2.20, -1.20, TURF, "grass"], [r * 2.20, r * 2.15, -0.75, TURF, "grass"], [r * 1.92, r * 1.98, -0.24, TURF.lerp(SUNNY, 0.35), "grass"],
		[r * 1.62, r * 1.72, 0.08, TURF.lerp(SUNNY, 0.75), "grass"], [r * 1.44, r * 1.47, 0.12, TURF.darkened(0.25), "grass"], [r * 1.41, r * 1.42, 0.04, EARTH.darkened(0.22), "soil"], [r * 1.28, r * 1.28, 0.11, EARTH, "soil"],
		[r * 1.10, r * 1.10, 0.10, EARTH.lightened(0.12), "soil"], [r * 1.0, r * 1.0, 0.02, EARTH.darkened(0.10), "soil"], [r * 0.97, r * 0.97, -0.10, DARK.lightened(0.10), "soil"], [r * 0.95, r * 0.95, -0.40, DARK, "soil"], [0.0, 0.0, -0.42, DARK, "soil"]], 30, 0.035)
	# The door, a little way in: boards in a round frame, a small round window and a knob.
	var d := r * 0.80
	m.glow = 0.0
	_rings(m, [[d, d, -0.40, Color("8d3327"), "wood"], [d, d, -0.215, Color("8d3327"), "wood"], [d * 0.95, d * 0.95, -0.185, Color("d9593c"), "wood"], [d * 0.84, d * 0.84, -0.185, Color("cf4f35"), "wood"],
		[d * 0.82, d * 0.82, -0.205, Color("8d3327"), "wood"], [0.0, 0.0, -0.205, Color("c8492f"), "wood"]], 26)
	m.stuff = "wood"
	for i in 5:
		var x := (i - 2) * d * 0.31
		var high := sqrt(maxf(0.0, d * d * 0.66 - x * x)) * 2.0
		m.box(Vector3(x, -0.196, 0), Vector3(d * 0.285, 0.030, high), m.vary(Color("d9593c"), 0.025), Vector3.ZERO, 0.003)
	m.stuff = "smooth"
	var at := Vector3(0, -0.17, -d * 0.24)
	var w := d * 0.30
	m.xf = m.xf * Transform3D(Basis.IDENTITY, at)
	_rings(m, [[w * 1.28, w * 1.28, -0.02, Color("e9dcc0"), "wood"], [w * 1.25, w * 1.25, 0.03, Color("f3e8cf"), "wood"], [w, w, 0.03, Color("e2d3b2"), "wood"], [w * 0.98, w * 0.98, 0.0, Color("8a5a30"), "wood"]], 16)
	m.glow = 1.0
	_rings(m, [[w, w, 0.006, Color("eda63f"), "smooth"], [0.0, 0.0, 0.010, Color("ffd070"), "smooth"]], 12)
	m.glow = 0.0
	m.stuff = "wood"
	m.box(Vector3(0, 0.022, 0), Vector3(w * 2.0, 0.022, 0.026), Color("f3e8cf"), Vector3.ZERO, 0.0)
	m.box(Vector3(0, 0.022, 0), Vector3(0.026, 0.022, w * 2.0), Color("f3e8cf"), Vector3.ZERO, 0.0)
	m.xf = _facing(p, out)
	m.stuff = "brass"
	m.ball(Vector3(d * 0.55, -0.135, d * 0.18), 0.045, Color("e8b84a"), 8, 6)
	m.stuff = ""
	m.glow = MATT
	# The turf hangs over the top of the lip a little, and grows on the brow.
	for i in 44:
		var a := lerpf(PI + 0.05, TAU - 0.05, (i + 0.5) / 44.0) + m.rng.randf_range(-0.03, 0.03)
		var way := Vector3(cos(a), 0, sin(a))
		var drop := m.rng.randf_range(0.11, 0.22)
		m.blade(Vector3(cos(a) * r * 1.46, 0.10, sin(a) * r * 1.49), Vector3(way.x * 0.05, 0.05, drop + way.z * 0.02), 0.030, TURF.darkened(0.12), SUNNY, 0.1, 0.03)
	m.xf = was
	var side := out.cross(Vector3.UP)
	for i in 26:
		var a := m.rng.randf_range(0.15, PI - 0.15)
		var back := m.rng.randf_range(0.10, 0.75)
		var k := r * lerpf(1.80, 2.16, smoothstep(0.1, 0.7, back))
		m.tuft(p + side * cos(a) * k - out * back + Vector3(0, sin(a) * k - 0.03, 0), 5, 0.24, TURF.darkened(0.12), SUNNY, 0.028, 0.6)
	m.glow = 0.0
	for i in 9:
		var a := lerpf(0.35, PI - 0.35, m.rng.randf())
		_flower(m, p + side * cos(a) * r * 1.84 - out * 0.16 + Vector3(0, sin(a) * r * 1.88, 0), 0.14, 0.050, Color("fbf3e2") if i % 3 else Color("f6c84c"))
	# The step, hollowed by feet, and the mat.
	var foot := Vector3(p.x, floor_y, p.z)
	m.stuff = "stone"
	m.ball(foot + out * 0.18 + Vector3(0, 0.01, 0), Vector3(0.56, 0.115, 0.34).x * Vector3(1, 0.20, 0.62), m.vary(STONE.lightened(0.08), 0.02), 16, 6, 0.03)
	m.stuff = ""


## A mat of plaited grass at `p`, worn thin in the middle.
static func mat(m: MeshKit, p: Vector3, out: Vector3) -> void:
	var side := out.cross(Vector3.UP)
	m.stuff = "wicker"
	m.glow = MATT
	m.surf(8, 5, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 0.92
		var y := (v - 0.5) * 0.52
		var edge := absf(u - 0.5) > 0.49 or absf(v - 0.5) > 0.49
		return p + side * x + out * y + Vector3(0, 0.004 if edge else 0.030, 0),
		func(u: float, v: float, _q: Vector3) -> Color:
			var plain := Color("d9b978").lerp(Color("b48a58"), smoothstep(0.35, 0.0, Vector2(u - 0.5, (v - 0.5) * 0.8).length()))
			return Color("3f7f86") if absf(absf(v - 0.5) - 0.3) < 0.05 else plain, false, false)
	for i in 14:
		var x := (i / 13.0 - 0.5) * 0.90
		for s: float in [-1.0, 1.0]:
			m.blade(p + side * x + out * 0.255 * s + Vector3(0, 0.012, 0), out * s * 0.07 + Vector3(0, 0.004, 0), 0.010, Color("d9b978"), Color("ecd9a4"), 0.0, 0.0)
	m.glow = 0.0
	m.stuff = ""


## A hole nobody uses: stopped with earth and grown over, or with a stone rolled against it.
static func shut_hole(m: MeshKit, p: Vector3, out: Vector3, r: float, stone: bool) -> void:
	var was := m.xf
	m.xf = _facing(p, out)
	m.glow = MATT
	var plug := EARTH.lerp(TURF, 0.45)
	var over := TURF.lerp(SUNNY, 0.35)
	# Behind it the turf goes down into the bank in a round back, for whoever stands up there. No further than that: a step behind one, somebody can stand.
	_rings(m, [[0.0, 0.0, -r * 2.35, over, "grass"], [r * 0.55, r * 0.55, -r * 2.28, over, "grass"], [r * 1.05, r * 1.02, -r * 2.00, over, "grass"], [r * 1.42, r * 1.38, -r * 1.50, over, "grass"],
		 [r * 1.64, r * 1.58, -r * 0.86, over, "grass"], [r * 1.65, r * 1.60, -0.10, over, "grass"], [r * 1.30, r * 1.32, 0.06, TURF.lerp(SUNNY, 0.6), "grass"], [r * 1.08, r * 1.10, 0.02, EARTH.darkened(0.30), "soil"],
		[r * 0.92, r * 0.92, -0.07, plug.darkened(0.12), "soil"], [r * 0.5, r * 0.5, 0.0, plug, "soil"], [0.0, 0.0, 0.03, plug.lightened(0.05), "soil"]], 18, 0.06)
	m.glow = 0.0
	m.xf = was
	var side := out.cross(Vector3.UP)
	if stone:
		m.stuff = "stone"
		m.ball(p + out * 0.14 - Vector3(0, r * 0.12, 0), Vector3(r * 0.82, r * 0.86, r * 0.82) * Vector3(absf(side.x) + 0.30, 1, absf(side.z) + 0.30).clampf(0.0, 1.0), m.vary(STONE.darkened(0.08), 0.02), 12, 8, 0.05)
		m.stuff = ""
	for i in 12:
		var a := m.rng.randf_range(0.1, PI - 0.1)
		m.tuft(p + side * cos(a) * r * 1.42 + out * 0.02 + Vector3(0, sin(a) * r * 1.42, 0), 4, 0.20, TURF.darkened(0.12), SUNNY, 0.026, 0.7)
	for i in 12:  # And on its back.
		var back := m.rng.randf_range(0.65, 1.95)
		var a := m.rng.randf_range(0.5, PI - 0.5)
		var k := r * 1.60 * sqrt(1.0 - pow(back / 2.42, 4.0))
		m.tuft(p + side * cos(a) * k - out * r * back + Vector3(0, sin(a) * k - 0.02, 0), 4, 0.18, TURF, SUNNY, 0.026, 0.7)
	for i in 5:
		m.tuft(p + side * (i - 2) * r * 0.42 + out * (0.20 if stone else 0.10) + Vector3(0, -r * 0.92, 0), 5, 0.26, TURF.darkened(0.15), SUNNY, 0.028, 0.5)


## Earth from below, tipped out here and patted flat on top, with the spade still in it.
static func mound(m: MeshKit, p: Vector3) -> void:
	m.glow = MATT
	m.stuff = "soil"
	m.surf(20, 5, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var i := roundi(v * 5.0)
		var r: float = [0.62, 0.52, 0.42, 0.35, 0.18, 0.0][i] * (1.0 + 0.05 * sin(a * 3.0) + 0.03 * sin(a * 7.0))
		return p + Vector3(cos(a) * r, [-0.05, 0.14, 0.33, 0.39, 0.385, 0.385][i], sin(a) * r * 0.90),
		func(u: float, v: float, _q: Vector3) -> Color: return Color("a3866a").lerp(Color("c9ad8c"), smoothstep(0.35, 0.7, v)).darkened(0.05 * sin(u * TAU * 6.0) * (1.0 - v)), true, false)
	m.glow = 0.0
	var foot := p + Vector3(0.12, 0.36, -0.10)
	var top := p + Vector3(0.22, 1.13, -0.20)
	m.stuff = "wood"
	m.tube([foot, top], [0.024, 0.021], Color("c99a62"), 6, 1)
	m.stick(top + Vector3(-0.10, 0.0, -0.02), top + Vector3(0.10, 0.01, 0.02), 0.022, Color("b5834e"), 6)
	m.stuff = "iron"
	m.box(foot + Vector3(0.0, 0.06, 0.0), Vector3(0.20, 0.22, 0.022), Color("7f8d92"), Vector3(-0.12, 0.2, -0.1), 0.004)
	m.stuff = ""


## A crooked post with a lantern hung from it. Gives the middle of the light.
static func lamp_post(m: MeshKit, p: Vector3, way: Vector3) -> Vector3:
	var top := p + Vector3(0.03, 1.52, 0)
	m.stuff = "wood"
	m.tube([p - Vector3(0, 0.25, 0), p + Vector3(-0.04, 0.8, 0.02), top, top + way * 0.16 + Vector3(0, 0.12, 0), top + way * 0.40 + Vector3(0, 0.08, 0)], [0.060, 0.050, 0.043, 0.036, 0.022], Color("a37c54"), 7, 12)
	var hook := top + way * 0.36 + Vector3(0, 0.07, 0)
	m.stuff = "iron"
	m.stick(hook, hook - Vector3(0, 0.12, 0), 0.008, Color("4c5a5e"), 4)
	var at := hook - Vector3(0, 0.27, 0)
	m.stuff = "smooth"
	m.tube([at + Vector3(0, 0.10, 0), at + Vector3(0, 0.16, 0)], [0.105, 0.030], Color("2f7f86"), 10, 1)
	m.tube([at - Vector3(0, 0.12, 0), at - Vector3(0, 0.085, 0)], [0.095, 0.088], Color("2f7f86"), 10, 1)
	m.glow = 1.2
	m.ball(at, Vector3(0.080, 0.115, 0.080), Color("ffc65e"), 8, 6)
	m.glow = 0.0
	m.stuff = "iron"
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		m.stick(at + Vector3(cos(a) * 0.083, -0.09, sin(a) * 0.083), at + Vector3(cos(a) * 0.083, 0.11, sin(a) * 0.083), 0.007, Color("4c5a5e"), 4)
	m.stuff = ""
	return at


## A bit of stovepipe coming up through the grass, with a hat on.
static func stovepipe(m: MeshKit, p: Vector3) -> void:
	m.stuff = "iron"
	m.tube([p - Vector3(0, 0.3, 0), p + Vector3(0.02, 0.42, 0), p + Vector3(0.0, 0.62, 0)], [0.085, 0.082, 0.082], Color("66757a"), 9, 3)
	m.tube([p + Vector3(0, 0.40, 0), p + Vector3(0, 0.46, 0)], [0.105, 0.105], Color("8b9a9d"), 9, 1)
	m.tube([p + Vector3(0, 0.70, 0), p + Vector3(0, 0.80, 0)], [0.17, 0.03], Color("55646a"), 10, 1)
	for i in 3:
		var a := i * TAU / 3.0
		m.stick(p + Vector3(cos(a) * 0.075, 0.60, sin(a) * 0.075), p + Vector3(cos(a) * 0.10, 0.72, sin(a) * 0.10), 0.010, Color("55646a"), 4)
	m.stuff = ""


# --- In the middle ------------------------------------------------------------------------------------------------------


## A post with a pointed arm for each way in `ways` (angles from +x towards +z). Nobody has written on any of them.
static func signpost(m: MeshKit, p: Vector3, ways: Array) -> void:
	m.stuff = "wood"
	m.tube([p - Vector3(0, 0.3, 0), p + Vector3(0.02, 1.2, 0), p + Vector3(0.05, 2.62, 0.02)], [0.082, 0.068, 0.060], Color("a8815a"), 8, 4)
	m.ball(p + Vector3(0.05, 2.65, 0.02), Vector3(0.085, 0.060, 0.085), Color("c9a677"), 8, 5)
	for i in ways.size():
		var a: float = ways[i]
		var long := Vector3(cos(a), 0.05 * sin(i * 2.0 + 1.0), sin(a)).normalized()
		var up := (Vector3.UP - long * long.y).normalized()
		var thick := long.cross(up)
		var at := p + Vector3(0.045, 2.40 - i * 0.235, 0.02)
		var c := m.vary([Color("e6cfa0"), Color("dcc08c"), Color("ead7ae"), Color("d8bc8a")][i % 4], 0.015)
		var half := 0.098
		var outline := [[-0.20, half * 0.9], [0.62, half], [0.82, 0.0], [0.62, -half], [-0.20, -half * 0.9]]
		for s: float in [1.0, -1.0]:  # Two faces, then the rim round them.
			var mid := at + long * 0.25 + thick * s * 0.024
			for k in outline.size():
				var q: Array = outline[k]
				var n: Array = outline[(k + 1) % outline.size()]
				m.quad(mid, at + long * q[0] + up * q[1] + thick * s * 0.024, at + long * (q[0] + n[0]) * 0.5 + up * (q[1] + n[1]) * 0.5 + thick * s * 0.024, at + long * n[0] + up * n[1] + thick * s * 0.024, c, at)
		for k in outline.size():
			var q: Array = outline[k]
			var n: Array = outline[(k + 1) % outline.size()]
			var a1: Vector3 = at + long * q[0] + up * q[1]
			var b1: Vector3 = at + long * n[0] + up * n[1]
			m.quad(a1 + thick * 0.024, b1 + thick * 0.024, b1 - thick * 0.024, a1 - thick * 0.024, c.darkened(0.22), at + long * 0.3)
		m.stuff = "iron"
		m.ball(at + thick * 0.070, 0.016, Color("6d6258"), 5, 3)
		m.ball(at - thick * 0.070, 0.016, Color("6d6258"), 5, 3)
		m.stuff = "wood"
	m.stuff = ""


## A flat stone for sitting on, dished in the middle by everybody who has.
static func seat(m: MeshKit, p: Vector3, half: Vector2, high: float, turn: float) -> void:
	m.stuff = "stone"
	var o := m.rng.randf() * TAU
	var c := m.vary(STONE, 0.03)
	var on := Basis(Vector3.UP, turn)
	m.surf(15, 7, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var i := roundi(v * 7.0)
		var r: float = [0.96, 1.04, 1.04, 0.98, 0.88, 0.60, 0.30, 0.0][i] * (1.0 + 0.05 * sin(a * 3.0 + o) + 0.035 * sin(a * 5.0 - o))
		var y: float = [-0.12, high * 0.35, high * 0.78, high * 0.96, high, high - 0.018, high - 0.032, high - 0.036][i]
		return p + on * Vector3(cos(a) * r * half.x, y, sin(a) * r * half.y),
		func(u: float, v: float, _q: Vector3) -> Color:
			var body := c.darkened(0.16).lerp(Pool.MOSS, 0.35 * smoothstep(0.3, 0.0, v) + 0.15 * maxf(0.0, sin(u * TAU * 2.0 + o)) * smoothstep(0.6, 0.2, v))
			return body.lerp(c.lightened(0.13), smoothstep(0.42, 0.75, v)), true)
	m.stuff = ""


## Bare earth where feet go: a strip along `way` (x and z), `wide` metres across, thinning to nothing at the ends that `fades` names.
static func trodden(m: MeshKit, way: Array, wide: float, floor_at: Callable, fades := Vector2(0, 1)) -> void:
	m.stuff = "soil"
	m.glow = MATT
	var o := m.rng.randf() * TAU
	var last := way.size() - 1
	var on := func(v: float) -> Vector2:
		var i := mini(int(v * last), last - 1)
		var a: Vector2 = way[i]
		var b: Vector2 = way[i + 1]
		return a.cubic_interpolate(b, way[i - 1] if i > 0 else a * 2.0 - b, way[i + 2] if i + 2 <= last else b * 2.0 - a, v * last - i)
	m.surf(6, last * 5, func(u: float, v: float) -> Vector3:
		var q: Vector2 = on.call(v)
		var d: Vector2 = (on.call(minf(v + 0.02, 1.0)) - on.call(maxf(v - 0.02, 0.0))).normalized()
		var thin := pow(clampf(v * 6.0 + 1.0 - fades.x, 0.0, 1.0), 0.6) * pow(clampf((1.0 - v) * 2.2 + 1.0 - fades.y, 0.0, 1.0), 0.6)
		var w := wide * thin * (1.0 + 0.16 * sin(v * last * 4.0 + o + 2.0 * float(u > 0.5)) + 0.09 * sin(v * last * 9.0 - o))
		q += Vector2(-d.y, d.x) * (u - 0.5) * w
		return Vector3(q.x, floor_at.call(q.x, q.y) + (0.004 if u in [0.0, 1.0] else 0.032), q.y),
		func(u: float, v: float, _q: Vector3) -> Color:
			var k := absf(u - 0.5) * 2.0
			return Color("d0b485").lerp(Color("b6a272"), smoothstep(0.55, 1.0, k)).darkened(0.04 * sin(v * 40.0 + u * 9.0)), false, false)
	m.glow = 0.0
	m.stuff = ""


## A round of trodden earth, the same, with an uneven edge.
static func worn_round(m: MeshKit, p: Vector3, r: float) -> void:
	m.stuff = "soil"
	m.glow = MATT
	m.surf(36, 4, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var far := r * v * (1.0 + 0.09 * sin(a * 3.0 + 0.7) + 0.06 * sin(a * 7.0) + 0.04 * sin(a * 12.0 + 1.0))
		return p + Vector3(cos(a) * far, 0.006 if v > 0.99 else 0.024, sin(a) * far),
		func(u: float, v: float, _q: Vector3) -> Color: return Color("d8bd90").lerp(Color("b6a272"), smoothstep(0.65, 1.0, v)).darkened(0.03 * sin(u * 37.0 + v * 8.0)), true, false)
	m.glow = 0.0
	m.stuff = ""


## A stone set level with the ground.
static func flagstone(m: MeshKit, p: Vector3, r: float) -> void:
	m.stuff = "stone"
	m.glow = MATT
	var o := m.rng.randf() * TAU
	var c := m.vary(STONE.lightened(0.05), 0.035)
	m.surf(9, 3, func(u: float, v: float) -> Vector3:
		var a := u * TAU + o
		var far: float = [1.0, 0.98, 0.84, 0.0][roundi(v * 3.0)] * r * (1.0 + 0.12 * sin(a * 2.0 + o) + 0.08 * sin(a * 3.0))
		return p + Vector3(cos(a) * far, [-0.06, 0.030, 0.052, 0.046][roundi(v * 3.0)], sin(a) * far * 0.82),
		func(_u: float, v: float, _q: Vector3) -> Color: return c.darkened(0.20 * (1.0 - v)), true)
	m.glow = 0.0
	m.stuff = ""


# --- Small things that grow ---------------------------------------------------------------------------------------------


## One flower on a stem, light enough to have a hundred of.
static func _flower(m: MeshKit, p: Vector3, high: float, r: float, color: Color) -> void:
	var lean := Vector3(m.rng.randf_range(-0.25, 0.25), 1, m.rng.randf_range(-0.10, 0.35)) * high
	m.blade(p, lean, 0.008, Color("6f8f45"), Color("8aa854"), 0.0, 0.05)
	m.stuff = "petal"
	var from := m.points.size()
	for i in 5:
		var a := i * TAU / 5.0 + p.x * 9.0
		m.blade(p + lean, Vector3(cos(a), 0.30, sin(a)) * r, r * 0.42, color.darkened(0.06), color, 0.0, 0.05)
	for i in range(from, m.points.size()):
		m.normals[i] = Vector3.UP
	m.ball(p + lean + Vector3(0, r * 0.22, 0), r * 0.30, Color("e9a93a") if color.b > 0.5 else Color("b8742c"), 4, 2)
	m.stuff = ""


## A clump of flowers with a few blades round their feet.
static func flowers(m: MeshKit, p: Vector3, count: int, color: Color, floor_at: Callable, wide := 0.34) -> void:
	for i in count:
		var a := i * 2.4 + p.x
		var q := Vector3(p.x + cos(a) * wide * sqrt((i + 0.4) / count), 0, p.z + sin(a) * wide * sqrt((i + 0.4) / count))
		q.y = floor_at.call(q.x, q.z)
		_flower(m, q, m.rng.randf_range(0.13, 0.25), m.rng.randf_range(0.046, 0.066), m.vary(color, 0.03))
		if i % 2 == 0:
			m.tuft(q, 3, 0.18, TURF.darkened(0.15), SUNNY, 0.022, 0.6)
