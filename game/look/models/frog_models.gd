class_name FrogModels
extends RefCounted
## The waterworks of the Green Pool: four stone frogs that spit, the gutter that feeds the first of them, the bowl that
## the last can fill, the sill that holds the outlet back, and the way in that has been under water. In the landing's own
## space.

const PLACES := [[3.35, -14.45], [-1.55, -12.65], [1.60, -12.70], [-3.45, -14.45]]  ## x and z of each, in the order the water takes.
const TOP := 0.40  ## What they sit on.
const MOUTH := Vector3(0, 0.60, 0.40)
const HEAD := Vector3(0, 0.84, 0.06)  ## Where water that comes from another lands.
const BOWL := Vector3(-5.25, 0.95, -14.45)
const BOWL_HIGH := 0.98  ## Of its rim over its foot, while it is empty.
const BOWL_LOW := 0.42
const RAIL := Vector3(5.55, 0.95, -11.35)
const DOOR := Vector3(-2.5, -0.78, -20.98)  ## The middle of the sill of the way in.
const STONE := Color("a7ab9b")
const DARK := Color("6d766c")
const MOSS := Color("5da046")
const PALE := Color("cfd0bd")
## Stones to walk on once the water is down: tile and height, counted from River Mouth.
const WAY := {Vector2i(3, -8): 0.22, Vector2i(4, -8): -0.32, Vector2i(5, -8): -0.68, Vector2i(5, -9): -0.68, Vector2i(5, -10): -0.68, Vector2i(5, -11): -0.68, Vector2i(5, -12): -0.68, Vector2i(5, -13): -0.68}
const BEHIND := Vector2i(6, -13)  ## A stone beside the fall that nobody points out.


static func frog(m: MeshKit) -> void:
	m.keep_shape = true  # There are four, and River Mouth draws them as well.
	var skin := func(_u: float, _v: float, p: Vector3) -> Color:
		var c := STONE.lerp(DARK, 0.65 * smoothstep(0.30, 0.0, p.y))
		return c.lerp(MOSS, 0.80 * smoothstep(0.05, -0.30, p.z) * smoothstep(0.20, 0.55, p.y))
	m.stuff = "stone"
	m.ball(Vector3(0, 0.30, -0.06), Vector3(0.33, 0.30, 0.37), skin, 14, 9)
	m.ball(Vector3(0, 0.62, 0.10), Vector3(0.31, 0.215, 0.295), skin, 16, 9)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.30, 0.19, -0.12), Vector3(0.155, 0.20, 0.28), skin, 9, 6)
		m.ball(Vector3(s * 0.33, 0.045, 0.13), Vector3(0.12, 0.055, 0.17), skin, 8, 4)
		m.tube([Vector3(s * 0.19, 0.42, 0.16), Vector3(s * 0.245, 0.20, 0.27), Vector3(s * 0.20, 0.03, 0.33)], [0.085, 0.062, 0.070], skin, 7, 4)
		m.ball(Vector3(s * 0.20, 0.035, 0.37), Vector3(0.105, 0.040, 0.10), skin, 8, 4)
		m.ball(Vector3(s * 0.17, 0.80, 0.09), Vector3(0.115, 0.115, 0.115), skin, 10, 7)
		m.ball(Vector3(s * 0.185, 0.812, 0.140), Vector3(0.078, 0.078, 0.078), PALE, 9, 6)
		m.ball(Vector3(s * 0.190, 0.815, 0.196), Vector3(0.050, 0.020, 0.026), Color("3c423c"), 8, 4)
	# A wide mouth, pursed round a hole.
	m.tube(range(9).map(func(i: int) -> Vector3:
		var a := lerpf(-1.05, 1.05, i / 8.0)
		return Vector3(sin(a) * 0.292, 0.575 + 0.050 * a * a, 0.10 + cos(a) * 0.286)), range(9).map(func(_i: int) -> float: return 0.014), DARK.darkened(0.25), 5, 12)
	m.ball(Vector3(0, 0.595, 0.385), Vector3(0.095, 0.085, 0.060), STONE.lightened(0.05), 11, 7)
	m.ball(Vector3(0, 0.597, 0.432), Vector3(0.048, 0.046, 0.020), Color("2c332f"), 9, 5)
	m.stuff = "moss"
	m.ball(Vector3(0.03, 0.795, -0.10), Vector3(0.20, 0.055, 0.16), MOSS, 9, 5, 0.12)
	m.stuff = ""


## The bowl, with the post it slides down. Its rim is at 0.
static func bowl(m: MeshKit) -> void:
	m.stuff = "stone"
	m.surf(22, 8, func(u: float, v: float) -> Vector3:
		var row := roundi(v * 8.0)
		var r: float = [0.10, 0.16, 0.34, 0.47, 0.52, 0.52, 0.46, 0.36, 0.0][row]
		var y: float = [-0.50, -0.36, -0.28, -0.12, -0.01, 0.03, 0.02, -0.14, -0.21][row]
		return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color: return STONE.lerp(MOSS, 0.75 * smoothstep(0.55, 0.0, v)) if v < 0.7 else DARK, true)
	m.tube([Vector3(0, -0.42, 0), Vector3(0, -1.3, 0)], [0.13, 0.13], DARK, 9, 1)
	for i in 6:  # Small crabs, going round it.
		var a := i * TAU / 6.0 + 0.26
		m.ball(Vector3(cos(a) * 0.475, -0.10, sin(a) * 0.475), Vector3(0.055, 0.045, 0.055), PALE, 7, 5)
	m.stuff = ""


## What never moves: the gutter, the post hole, Olive's rail, the sill under the stepping stones, and the way in.
static func around(m: MeshKit) -> void:
	m.keep_shape = true
	# Half a hollow trunk brings water from between the roots of the fig.
	var from := Vector3(5.35, 1.72, -15.15)
	var to := Vector3(PLACES[0][0] + 0.24, 1.42, PLACES[0][1] - 0.12)
	var across := (to - from).cross(Vector3.UP).normalized()
	m.stuff = "bark"
	m.surf(9, 6, func(u: float, v: float) -> Vector3:
		var a := lerpf(PI * 0.98, TAU * 1.01, u)
		return from.lerp(to, v) + across * cos(a) * 0.17 + Vector3(0, sin(a) * 0.15 - 0.03 * sin(v * PI), 0), func(u: float, _v: float, _p: Vector3) -> Color: return Color("8a6b4d").lerp(MOSS, 0.6 * absf(u - 0.5) * 2.0), false, false)
	m.stick(Vector3(4.35, 0.5, -14.72), Vector3(4.42, 1.52, -14.78), 0.055, Color("7a5f48"))
	m.stuff = "stone"
	m.tube([BOWL + Vector3(0, -0.10, 0), BOWL + Vector3(0, 0.10, 0)], [0.34, 0.27], DARK, 12, 1)
	# The stepping stones stand on a sill, so the outlet stays full when the pool goes down.
	for i in 6:
		m.box(Vector3(-0.95 + i * 0.66, -0.55, -11.92 + 0.04 * sin(i * 2.0)), Vector3(0.70, 1.80 + 0.05 * sin(i * 3.0), 0.42), m.vary(DARK.lerp(MOSS, 0.35 * float(i % 2)), 0.03), Vector3(0, 0.05 * sin(i * 5.0), 0), 0.03)
	m.stuff = ""
	rail(m)
	way(m)


## A rail of towels that have been dry for years.
static func rail(m: MeshKit) -> void:
	var wood := Color("9a7554")
	for x: float in [-0.58, 0.58]:
		m.stick(RAIL + Vector3(x, 0, 0), RAIL + Vector3(x * 0.95, 1.30, 0), 0.040, wood)
	m.stick(RAIL + Vector3(-0.68, 1.25, 0), RAIL + Vector3(0.68, 1.25, 0), 0.036, wood)
	if not Story.on:
		towels(m)


## By themselves in the main story, where they don't always hang there (world/pool_home.gd).
static func towels(m: MeshKit) -> void:
	m.stuff = "cloth"
	for t: Array in [[-0.42, 0.46, 0.72, Color("f4ecd9"), Color("d9694a")], [0.08, 0.42, 0.60, Color("dfeef0"), Color("3f83a8")], [0.50, 0.32, 0.78, Color("f6e3a8"), Color("c98a2e")]]:
		m.surf(3, 12, func(u: float, v: float) -> Vector3:
			var down: float = t[2] * (absf(v - 0.45) - 0.03)
			return RAIL + Vector3(t[0] + (u - 0.5) * t[1], 1.29 - maxf(0.0, down), 0.045 * signf(v - 0.45) * smoothstep(0.0, 0.12, absf(v - 0.45)) + 0.014 * sin(u * 9.0 + v * 4.0)),
			func(_u: float, v: float, _p: Vector3) -> Color: return t[4] if roundi(v * 12.0) in [1, 2, 10, 11] else t[3], false, false)
	m.stuff = ""


## The way to the arch, stone after stone, and the arch itself, beside the foot of the fall.
static func way(m: MeshKit) -> void:
	m.stuff = "stone"
	for t: Vector2i in WAY:
		if t.y > -8 or t.x < 5:
			continue
		m.box(Vector3(t.x - 7.5, WAY[t] - 0.30, t.y - 7.5), Vector3(0.96, 0.60, 0.93), m.vary(STONE.lerp(DARK, 0.25), 0.05), Vector3(0, 0.05 * sin(t.y * 2.0), 0), 0.03)
	m.box(Vector3(-1.25, -0.95, -20.65), Vector3(0.80, 0.50, 0.62), DARK, Vector3(0, 0.2, 0), 0.04)
	m.box(Vector3(0.40, -0.80, -21.28), Vector3(1.5, 0.66, 0.62), DARK.darkened(0.2), Vector3(0, 0.05, 0), 0.05)  # Somewhere dry to sit, behind the fall.
	var at := DOOR
	m.box(at + Vector3(0, -0.20, 0.10), Vector3(1.40, 0.40, 0.50), STONE, Vector3.ZERO, 0.02)
	for s: float in [-1.0, 1.0]:
		for i in 2:
			m.box(at + Vector3(s * 0.66, 0.25 + i * 0.44, 0.06), Vector3(0.34, 0.45, 0.46), m.vary(STONE, 0.05), Vector3(0, 0, 0.02 * s), 0.025)
	for i in 7:
		var a := lerpf(0.10, PI - 0.10, i / 6.0)
		m.box(at + Vector3(cos(a) * 0.68, 0.93 + sin(a) * 0.62, 0.07), Vector3(0.30, 0.36, 0.48), m.vary(PALE if i == 3 else STONE, 0.05), Vector3(0, 0, a - PI * 0.5), 0.025)
	m.ball(at + Vector3(0, 1.57, 0.31), Vector3(0.085, 0.065, 0.040), PALE, 9, 6)  # Somebody small on the keystone, in a shell.
	m.stuff = "smooth"
	m.glow = 1.0
	m.surf(8, 8, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 1.08
		return at + Vector3(x, lerpf(0.0, 0.90 + sqrt(maxf(0.0, 0.30 - x * x)), v), -0.10),
		func(u: float, v: float, _p: Vector3) -> Color: return Color("0b1512").lerp(Color("ffb860"), 0.75 * exp(-10.0 * (pow(u - 0.55, 2.0) + pow(v - 0.35, 2.0)))), false, false)
	m.glow = 0.0
	m.stuff = ""
