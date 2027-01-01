class_name SpringModels
extends RefCounted
## What the neighbours beside the Green Pool have put there for themselves: a warm spring in a ring of stones, with a pipe that
## comes from somewhere further round the coast, the jug to top it up with, and a bed made of towels.

const WIDE := 0.60  ## The water, from its middle.
const DEEP := 0.80  ## How much shorter it is from front to back, so that people can stand on both sides.
const WATER := 0.25  ## Its height over the ground.
const JUG := Vector3(-0.42, 0.27, 0.47)  ## On the stones in front, seen from the middle. Anywhere on the ground somebody hides it.
const JUG_BIG := 1.3
const MOUTH := Vector3(-0.62, 0.62, 0.10)  ## Of the pipe.
const STONE := Color("a7ab9b")
const DARK := Color("6d766c")
const MOSS := Color("5da046")
const PALE := Color("d5d2bb")
const COPPER := Color("c9793f")
const GREEN := Color("6fb39a")  ## What copper turns in the wet.
const CREAM := Color("f4ecd9")
const BLUE := Color("3f83a8")
const CORAL := Color("d9694a")


## The ring, the seat inside it, and the pipe.
static func spring(m: MeshKit) -> void:
	m.keep_shape = true
	m.stuff = "stone"
	m.surf(18, 3, func(u: float, v: float) -> Vector3:  # What holds the water.
		var row := roundi(v * 3.0)
		var r: float = [0.74, 0.70, 0.62, 0.58][row]
		return Vector3(cos(u * TAU) * r, [-0.10, 0.20, 0.24, 0.02][row], sin(u * TAU) * r * DEEP), func(_u: float, v: float, _p: Vector3) -> Color: return DARK.lerp(MOSS, 0.5 * (1.0 - v)), true)
	for i in 11:  # Round stones, no two alike.
		var a := i * TAU / 11.0 + 0.2
		var big := 0.155 + 0.030 * sin(i * 2.7)
		var turn := Vector3(cos(a), 0, sin(a))
		m.ball(turn * Vector3(0.69, 0, 0.69 * DEEP) + Vector3(0, 0.19 + 0.03 * sin(i * 4.1), 0), Vector3(big * (0.8 + 0.35 * absf(turn.z)), 0.125 + 0.02 * sin(i * 3.3), big * (0.8 + 0.35 * absf(turn.x))),
			m.vary(PALE.lerp(STONE, 0.5 + 0.5 * sin(i * 5.0)), 0.04), 9, 6)
	m.stuff = "moss"
	for i in 5:
		var a := i * 1.31 + 0.7
		m.ball(Vector3(cos(a) * 0.80, 0.09, sin(a) * 0.80 * DEEP), Vector3(0.17, 0.08, 0.13), m.vary(MOSS, 0.04), 8, 4, 0.10)
	# Old copper, out of the rock and over the edge.
	m.stuff = "smooth"
	var skin := func(_u: float, v: float, p: Vector3) -> Color: return COPPER.lerp(GREEN, clampf(0.35 + 0.5 * sin(p.x * 21.0 + p.y * 17.0) - 0.5 * v, 0.0, 0.85))
	m.tube([Vector3(-0.80, -0.10, -0.66), Vector3(-0.78, 0.42, -0.62), Vector3(-0.74, 0.74, -0.42), Vector3(-0.68, 0.78, -0.14), MOUTH], [0.050, 0.050, 0.050, 0.050, 0.052], skin, 8, 12)
	m.tube([MOUTH + Vector3(-0.016, 0.022, -0.018), MOUTH + Vector3(0.030, -0.050, 0.030)], [0.055, 0.105], COPPER.lightened(0.08), 10, 1)  # It opens like a horn. That is why it can be heard.
	m.ball(MOUTH + Vector3(0.030, -0.050, 0.030), Vector3(0.090, 0.030, 0.090), Color("33241d"), 9, 4)
	m.tube([Vector3(-0.78, 0.36, -0.62), Vector3(-0.78, 0.44, -0.62)], [0.068, 0.068], COPPER.darkened(0.15), 8, 1)
	m.stuff = ""


## A copper jug. Its foot is at 0 and its lip looks along -x.
static func jug(m: MeshKit) -> void:
	m.keep_shape = true
	m.stuff = "smooth"
	m.surf(14, 7, func(u: float, v: float) -> Vector3:
		var row := roundi(v * 7.0)
		var r: float = [0.0, 0.105, 0.145, 0.150, 0.095, 0.085, 0.115, 0.080][row]
		var lip := 0.06 * maxf(0.0, -cos(u * TAU)) * float(row == 6)
		return Vector3(cos(u * TAU) * (r + lip), [0.0, 0.0, 0.09, 0.19, 0.30, 0.34, 0.385, 0.35][row], sin(u * TAU) * r) * JUG_BIG, func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("33241d") if v > 0.95 else COPPER.lerp(COPPER.lightened(0.25), smoothstep(0.3, 0.6, v)), true)
	m.tube([Vector3(0.08, 0.35, 0), Vector3(0.20, 0.34, 0), Vector3(0.23, 0.22, 0), Vector3(0.14, 0.12, 0)].map(func(p: Vector3) -> Vector3: return p * JUG_BIG), [0.024, 0.026, 0.026, 0.021], COPPER.darkened(0.12), 6, 7)
	m.stuff = ""


## The surface, with (red) how far out each point is, as the bath house has it.
static func water() -> ArrayMesh:
	var points := PackedVector3Array([Vector3(0, WATER, 0)])
	var colors := PackedColorArray([Color.BLACK])
	var indices := PackedInt32Array()
	for i in 20:
		points.append(Vector3(cos(i * TAU / 20.0) * (WIDE + 0.03), WATER, sin(i * TAU / 20.0) * (WIDE + 0.03) * DEEP))
		colors.append(Color(1, 0, 0))
		indices.append_array([0, 1 + i, 1 + (i + 1) % 20])
	return BathModels._sheet(points, colors, indices, PackedVector2Array())


## Two soft sheets that stand over it.
static func steam() -> ArrayMesh:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for p: Array in [[Vector3(-0.05, 0.85, -0.25), 0.62, 0.70, 1.0], [Vector3(-0.1, 0.62, 0.30), 0.62, 0.45, 0.7]]:
		var k := points.size()
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			points.append(p[0] + Vector3(c.x * p[1], c.y * p[2], 0))
			colors.append(Color(0, p[3], fposmod(k * 0.23 + 0.1, 1.0)))
			uvs.append(Vector2(c.x * 0.5 + 0.5, 0.5 - c.y * 0.5))
		indices.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
	return BathModels._sheet(points, colors, indices, uvs)


## Towels folded and pushed up into a ring, with a rolled one for a pillow. `low` leaves only the folded pile.
static func bed(m: MeshKit, put_away := false) -> void:
	m.keep_shape = true
	m.stuff = "cloth"
	if put_away:
		for i in 3:
			m.box(Vector3(0.02 * sin(i * 3.0), 0.045 + 0.075 * i, 0), Vector3(0.42, 0.07, 0.30), [CREAM, Color("dfeef0"), Color("f6e3a8")][i], Vector3(0, 0.12 * sin(i * 2.0), 0), 0.012)
		m.stuff = ""
		return
	var stripes := func(base: Color, line: Color) -> Callable:
		return func(u: float, _v: float, _p: Vector3) -> Color: return line if roundi(u * 26.0) % 7 in [1, 2] else base
	m.surf(26, 5, func(u: float, v: float) -> Vector3:  # The nest.
		var row := roundi(v * 5.0)
		var a := u * TAU
		var r: float = [0.52, 0.55, 0.47, 0.36, 0.28, 0.0][row] * (1.0 + 0.05 * sin(a * 5.0))
		return Vector3(cos(a) * r, [0.0, 0.09, 0.155, 0.11, 0.055, 0.05][row] + 0.015 * sin(a * 3.0 + row) * float(row in [1, 2, 3]), sin(a) * r * 0.82), stripes.call(CREAM, CORAL), true)
	m.surf(8, 8, func(u: float, v: float) -> Vector3:  # One thrown over the edge.
		var x := (u - 0.5) * 0.34
		var z := lerpf(0.12, 0.60, v)
		var up := 0.075 + 0.10 * exp(-pow((z - 0.36) / 0.09, 2.0)) if z < 0.46 else lerpf(0.075, 0.012, smoothstep(0.46, 0.54, z))
		return Vector3(0.12 + x + 0.03 * sin(v * 4.0), up + 0.008 * sin(u * 9.0), z), func(_u: float, v: float, _p: Vector3) -> Color: return BLUE if roundi(v * 8.0) in [6, 7] else Color("dfeef0"), false, false)
	m.tube([Vector3(-0.32, 0.17, -0.17), Vector3(-0.10, 0.19, -0.26), Vector3(0.12, 0.175, -0.27)], [0.075, 0.080, 0.070], func(_u: float, v: float, _p: Vector3) -> Color: return Color("c98a2e") if roundi(v * 6.0) in [1, 5] else Color("f6e3a8"), 9, 6)
	m.stuff = ""


## A teaspoon, lying along x with its bowl at +x. There is a letter on its handle, too small to read from standing.
static func spoon(m: MeshKit) -> void:
	m.keep_shape = true
	m.stuff = "smooth"
	var silver := Color("cfd6da")
	m.tube([Vector3(-0.13, 0.012, 0), Vector3(-0.02, 0.020, 0), Vector3(0.06, 0.012, 0)], [0.012, 0.007, 0.009], silver, 6, 6)
	m.ball(Vector3(-0.135, 0.012, 0), Vector3(0.026, 0.008, 0.018), silver.lightened(0.1), 8, 4)
	m.ball(Vector3(0.095, 0.012, 0), Vector3(0.042, 0.013, 0.028), silver.lightened(0.15), 10, 5)
	m.ball(Vector3(0.095, 0.021, 0), Vector3(0.031, 0.006, 0.020), silver.darkened(0.35), 8, 4)
	m.stuff = ""


## A strip torn off a towel, rolled up.
static func strip(m: MeshKit) -> void:
	m.keep_shape = true
	m.stuff = "cloth"
	m.tube([Vector3(0, 0.045, -0.035), Vector3(0, 0.045, 0.035)], [0.046, 0.046], CREAM, 12, 1)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(0, 0.045, s * 0.035), Vector3(0, 0.045, s * 0.037)], [0.046, 0.012], CORAL, 12, 1)
	m.box(Vector3(0.09, 0.006, 0), Vector3(0.14, 0.008, 0.07), CREAM, Vector3(0, 0.1, 0), 0.004)
	m.stuff = ""


## Water out of the jug's lip.
static func pour(from: Vector3, to: Vector3) -> ArrayMesh:
	var m := MeshKit.new(3)
	m.glow = 0.25
	m.tube([from, from.lerp(to, 0.35) + Vector3(0, 0.02, 0), to], [0.030, 0.024, 0.034], Color("d8f1ee"), 7, 7)
	return m.mesh()


## A shelf somebody small has made: a bit of board on the two halves of a broken soap dish, with what belongs on it.
static func shelf(m: MeshKit) -> void:
	m.keep_shape = true
	m.stuff = "wood"
	m.box(Vector3(0, 0.150, 0), Vector3(0.46, 0.026, 0.17), Color("b98a57"), Vector3(0, 0, 0.035), 0.008)
	m.stuff = "smooth"
	for s: float in [-1.0, 1.0]:  # The halves, on end.
		m.surf(10, 3, func(u: float, v: float) -> Vector3:
			var a := u * PI
			var row := roundi(v * 3.0)
			var r: float = [0.082, 0.078, 0.066, 0.0][row]
			return Vector3(s * (0.145 + 0.020 * v), 0.138 - 0.138 * sin(a) * r / 0.082 if row < 3 else 0.09, -cos(a) * r), func(_u: float, v: float, _p: Vector3) -> Color: return Color("dfeef0") if v < 0.2 else BLUE, false, false)
	m.ball(Vector3(-0.12, 0.183, 0.01), Vector3(0.050, 0.022, 0.035), Color("f3d9d2"), 9, 5)  # What is left of the soap.
	m.tube([Vector3(0.02, 0.160, 0), Vector3(0.02, 0.215, 0)], [0.026, 0.031], COPPER, 9, 1)
	m.stuff = "cloth"
	for i in 2:
		m.box(Vector3(0.145, 0.186 + 0.024 * i, 0), Vector3(0.12, 0.022, 0.10), [CREAM, CORAL][i], Vector3(0, 0.15 * i, 0.03), 0.007)
	m.stuff = ""
