class_name BurrowModels
extends RefCounted
## What stands in the rooms inside the hill, and the hill's own face: round doors, props, lips of patted earth, furniture
## and the turf over it all. `p` is where a thing stands on the floor, unless it says otherwise.

const EARTH := Color("b28a64")
const DAMP := Color("8c6a50")
const TURF := Color("dcc57c")
const TURF_DARK := Color("a89c56")
const TIMBER := Color("a5794f")
const ROOT := Color("8a6a4e")
const PAINT := Color("2f7f86")  ## The front door and the one within are painted from the same pot.
const COAT := Color("e0a63c")
const COLLAR := Color("7a5a78")
const MATT := -1.75
const DAYLIGHT := Color("fff3cf")


static func _matt(m: MeshKit, what := "soil") -> void:
	m.glow = MATT
	m.stuff = what


static func _done(m: MeshKit) -> void:
	m.glow = 0.0
	m.stuff = ""


# --- The earth ----------------------------------------------------------------------------------------------------------


## A soft roll of patted earth along the top of the walls, and a smaller one where they meet the floor. `line` runs round
## the rooms (x and z), with `out` pointing into the earth at each of its points.
static func lips(m: MeshKit, line: PackedVector2Array, out: PackedVector2Array, floor_y: float, top: float) -> void:
	_matt(m)
	var n := line.size() - 1
	var bump := func(i: int) -> float: return 1.0 + 0.20 * sin(i * 0.9) + 0.14 * sin(i * 2.3 + 1.0)
	m.surf(n, 5, func(u: float, v: float) -> Vector3:
		var i := roundi(u * n)
		var k := roundi(v * 5.0)
		var fat: float = bump.call(i)
		var side: float = [0.03, -0.10, -0.09, 0.06, 0.30, 0.52][k]
		if k > 3:  # Its back runs out over the earth, further here than there.
			side *= 1.0 + 0.45 * sin(i * 0.37 + 1.0) * sin(i * 0.13)
		var up: float = [-0.42, -0.20, -0.03, 0.07, 0.055, -0.03][k]
		var q := line[i] + out[i] * side * (fat if side < 0.0 else 1.0)
		return Vector3(q.x, top + up * fat, q.y),
		func(u: float, v: float, _q: Vector3) -> Color:
			var c: Color = DAMP.lerp(EARTH.lightened(0.14), [0.15, 0.55, 0.95, 0.9, 0.40, 0.0][roundi(v * 5.0)])
			return c.darkened(0.07 * (0.5 + 0.5 * sin(u * n * 0.55))), false, false)
	m.surf(n, 3, func(u: float, v: float) -> Vector3:
		var i := roundi(u * n)
		var k := roundi(v * 3.0)
		var fat: float = bump.call(i + 7)
		var side: float = [0.04, -0.03, -0.10, -0.17][k]
		var q := line[i] + out[i] * side
		return Vector3(q.x, floor_y + [0.30, 0.13, 0.045, -0.02][k] * fat, q.y),
		func(_u: float, v: float, _q: Vector3) -> Color: return DAMP.lerp(EARTH, 0.35 + 0.65 * v), false, false)
	_done(m)


## A stone in a wall, or a root that has come out of it to see. `out` is into the earth.
static func in_wall(m: MeshKit, at: Vector3, out: Vector3, what: int) -> void:
	if what % 3 != 0:
		var s := m.rng.randf_range(0.07, 0.15)
		m.stuff = "stone"
		m.ball(at, Vector3(s * 1.2, s * 0.85, s * 1.1), m.vary([Color("c7b299"), Color("a5917e"), Color("d9c4a2")][what % 3 + (what / 3) % 2 - 1], 0.04), 7, 5, 0.10)
		m.stuff = ""
		return
	var along := out.cross(Vector3.UP) * m.rng.randf_range(-0.16, 0.16)
	var long := m.rng.randf_range(0.28, 0.55)
	var from := at + out * 0.10
	m.tube([from, at - out * 0.10 + along * 0.3 - Vector3(0, 0.05, 0), at - out * 0.13 + along - Vector3(0, long * 0.6, 0), at - out * 0.07 + along * 1.6 - Vector3(0, long, 0)], [0.035, 0.028, 0.018, 0.005], m.vary(ROOT, 0.06), 5, 6)


## Two posts and a beam that hold up the mouth of a passage. `a` and `b` are the feet.
static func props(m: MeshKit, a: Vector3, b: Vector3, high := 2.12) -> void:
	var along := (b - a).normalized()
	for foot: Vector3 in [a, b]:
		var lean := along * (0.03 if foot == a else -0.03)
		m.tube([foot - Vector3(0, 0.05, 0), foot + Vector3(0, high * 0.5, 0) + lean, foot + Vector3(0, high, 0)], [0.078, 0.066, 0.070], m.vary(TIMBER, 0.05), 7, 4)
	var top := Vector3(0, high + 0.05, 0)
	m.tube([a + top - along * 0.24, (a + b) * 0.5 + top + Vector3(0, 0.03, 0), b + top + along * 0.24], [0.085, 0.078, 0.088], m.vary(TIMBER.lightened(0.07), 0.04), 7, 5)
	for foot: Vector3 in [a, b]:
		HomeKit.binding(m, foot + Vector3(0, high - 0.06, 0), 0.078, 0.10, 2)


## A lantern hanging at `at`, which is where its ring is. It is 0.36 high.
static func lantern(m: MeshKit, at: Vector3) -> void:
	m.stuff = "iron"
	m.tube([at + Vector3(-0.05, -0.05, 0), at, at + Vector3(0.05, -0.05, 0)], [0.008, 0.008, 0.008], HomeKit.IRON, 4, 6)
	HomeKit.turned(m, at, [[-0.05, 0.02], [-0.07, 0.05], [-0.11, 0.095], [-0.12, 0.08], [-0.12, 0.0]], HomeKit.IRON, 8)
	HomeKit.turned(m, at, [[-0.36, 0.0], [-0.36, 0.085], [-0.325, 0.09], [-0.32, 0.0]], HomeKit.IRON, 8)
	m.stuff = "smooth"
	m.glow = 1.0
	m.ball(at + Vector3(0, -0.22, 0), Vector3(0.072, 0.105, 0.072), Color("ffd98a"), 8, 6)
	_done(m)
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		m.stick(at + Vector3(cos(a) * 0.083, -0.33, sin(a) * 0.083), at + Vector3(cos(a) * 0.083, -0.11, sin(a) * 0.083), 0.007, HomeKit.IRON, 4)


## A point on the edge of a door, `a` round from the right. `square` is 2 for a round one, and more for squarer shoulders.
static func _edge(a: float, half: Vector2, square: float) -> Vector2:
	return Vector2(cos(a), sin(a)) * half * pow(pow(absf(cos(a)), square) + pow(absf(sin(a)), square), -1.0 / square)


## The leaf of a door, of planks, `half` as wide and high as that, standing with its left edge at the hinge and its
## middle `up` above it. It faces +z and is painted on both sides.
static func leaf(m: MeshKit, half: Vector2, up: float, color := PAINT, square := 2.0) -> void:
	var c := Vector3(half.x, up, 0)
	m.stuff = "wood"
	var count := 5
	var tall := func(x: float) -> float: return half.y * pow(maxf(0.0, 1.0 - pow(absf(x) / half.x, square)), 1.0 / square)
	for i in count:  # Planks, cut to the round.
		var x0 := half.x * (2.0 * i / count - 1.0) + 0.008
		var x1 := half.x * (2.0 * (i + 1) / count - 1.0) - 0.008
		var tone := m.vary(color, 0.035)
		for side: float in [1.0, -1.0]:
			m.surf(4, 4, func(u: float, v: float) -> Vector3:
				var x := lerpf(x0, x1, u)
				var bulge := 0.004 * sin(u * PI)
				return c + Vector3(x, tall.call(x) * (v * 2.0 - 1.0), side * (0.030 + bulge)), tone, false, true)
	var ring_at := []
	var thick := []
	for i in 29:
		var q := _edge(i * TAU / 28.0, half - Vector2(0.03, 0.03), square)
		ring_at.append(c + Vector3(q.x, q.y, 0.0))
		thick.append(0.042)
	m.tube(ring_at, thick, color.darkened(0.16), 6, 28)
	m.stuff = "iron"
	for y: float in [-0.45, 0.45]:  # Straps of the hinge.
		for z: float in [-0.040, 0.040]:
			m.box(c + Vector3(-half.x * 0.42, y * half.y, z), Vector3(half.x, 0.055, 0.016), HomeKit.IRON, Vector3.ZERO, 0.004)
			m.ball(c + Vector3(half.x * 0.10, y * half.y, z * 1.1), Vector3(0.045, 0.045, 0.012), HomeKit.IRON, 8, 4)
	m.stuff = "brass"
	for z: float in [-0.07, 0.07]:
		m.ball(c + Vector3(half.x * 0.68, -0.02, z), Vector3(0.05, 0.05, 0.035), HomeKit.BRASS, 10, 7)
		m.ball(c + Vector3(half.x * 0.68, -0.02, z * 0.55), Vector3(0.07, 0.07, 0.010), HomeKit.BRASS.darkened(0.1), 10, 4)
	m.stuff = ""


## The frame of a door: `c` is its middle, `right` the way it runs.
static func ring(m: MeshKit, c: Vector3, right: Vector3, half: Vector2, fat: float, color := TIMBER, sides := 28, square := 2.0) -> void:
	var line := []
	var thick := []
	for i in sides + 1:
		var q := _edge(i * TAU / sides, half, square)
		line.append(c + right * q.x + Vector3(0, q.y, 0))
		thick.append(fat)
	if m.stuff == "":
		m.stuff = "wood"
	m.tube(line, thick, color, 7, sides)
	m.stuff = ""


## A wall of patted earth with a hole for a door: `wide` is how far it reaches to either side, from the floor to `high`.
static func pierced(m: MeshKit, foot: Vector3, right: Vector3, wide: float, high: float, half: Vector2, up: float, square: float) -> void:
	_matt(m)
	var face := right.cross(Vector3.UP).normalized()
	for side: float in [1.0, -1.0]:
		m.surf(40, 3, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var d := Vector2(cos(a), sin(a))
			var far := minf(wide / maxf(absf(d.x), 0.001), ((high - up) if d.y > 0.0 else up + 0.03) / maxf(absf(d.y), 0.001))
			var q := _edge(a, half, square).lerp(d * far, v)
			var thick: float = [0.045, 0.065, 0.06, 0.05][roundi(v * 3.0)]
			return foot + right * q.x + Vector3(0, up + q.y, 0) + face * side * thick,
			func(u: float, v: float, q: Vector3) -> Color:
				return EARTH.lerp(DAMP, 0.25 + 0.3 * v + 0.12 * sin(q.y * 7.0 + u * 9.0)), false, true)
	m.tube([foot + right * -wide + Vector3(0, high, 0), foot + Vector3(0, high + 0.05, 0), foot + right * wide + Vector3(0, high, 0)], [0.12, 0.11, 0.12], EARTH.lightened(0.05), 7, 6)
	_done(m)


## The door at the far end of the rooms. It is set in the wall behind it, shut, and the day shows all the way round it.
static func far_door(m: MeshKit, p: Vector3) -> void:
	var r := 0.76
	var up := 0.84
	var c := p + Vector3(0, up, 0)
	m.glow = -0.5
	m.stuff = "smooth"
	m.surf(28, 1, func(u: float, v: float) -> Vector3:
		return c + Vector3(cos(u * TAU) * r * 1.2 * v, sin(u * TAU) * r * 1.2 * v, 0.02), DAYLIGHT, true, false)
	# What the day throws through the gap: on the floor, and up the inside of the frame.
	m.surf(12, 2, func(u: float, v: float) -> Vector3:
		return p + Vector3((u - 0.5) * lerpf(1.15, 2.1, v), 0.018, 0.10 + v * 1.0), func(_u: float, v: float, _q: Vector3) -> Color: return DAYLIGHT.lerp(Color("d3a06c"), v), false, false)
	_done(m)
	var at := m.xf
	m.xf = at * Transform3D(Basis.IDENTITY, p + Vector3(-r * 0.92, 0, 0.065))
	leaf(m, Vector2.ONE * r * 0.92, up, Color("e07a4e"))
	m.xf = at
	ring(m, c + Vector3(0, 0, 0.05), Vector3.RIGHT, Vector2.ONE * r * 1.20, 0.080, TIMBER.lightened(0.12))
	m.stuff = "stone"
	for i in 9:  # Stones set round the top of it.
		var a := lerpf(0.10, PI - 0.10, i / 8.0)
		m.ball(c + Vector3(cos(a) * r * 1.42, sin(a) * r * 1.42, 0.02), Vector3(0.115, 0.115, 0.09), m.vary(Color("cdbb9f"), 0.05), 8, 5, 0.06)
	m.box(p + Vector3(0, 0.012, 0.13), Vector3(1.1, 0.05, 0.26), Color("bcab92"), Vector3.ZERO, 0.012)
	m.stuff = ""


# --- The hall -----------------------------------------------------------------------------------------------------------


## A rag rug: rings of plaited cloth, each from another old shirt.
static func rug(m: MeshKit, p: Vector3, half: Vector2, colors: Array) -> void:
	var was := m.stuff
	m.stuff = "cloth"
	var bands := colors.size()
	for i in bands:
		var a := float(i) / bands
		var b := float(i + 1) / bands
		m.surf(26, 1, func(u: float, v: float) -> Vector3:
			var k := lerpf(a, b, v)
			return p + Vector3(cos(u * TAU) * half.x * k, 0.016 + 0.004 * sin(u * 70.0) - 0.006 * float(k == 1.0), sin(u * TAU) * half.y * k), colors[i], true, false)
	m.stuff = was


static func table(m: MeshKit, p: Vector3, r: float, high: float) -> void:
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		var out := Vector3(cos(a), 0, sin(a))
		m.tube([p + out * r * 0.72, p + out * r * 0.50 + Vector3(0, high * 0.6, 0), p + out * r * 0.45 + Vector3(0, high, 0)], [0.045, 0.055, 0.07], HomeKit.DARK_WOOD, 6, 4)
	m.stuff = "wood"
	HomeKit.turned(m, p, [[high - 0.02, 0.0], [high - 0.02, r * 0.94], [high + 0.015, r], [high + 0.05, r * 0.98], [high + 0.055, r * 0.9], [high + 0.05, 0.0]], HomeKit.WOOD.lightened(0.06), 22)
	m.stuff = ""
	var y := high + 0.052
	var glazes := [HomeKit.CORAL, HomeKit.CREAM, HomeKit.SEA, HomeKit.GOLD, HomeKit.PLUM, HomeKit.LEAF, HomeKit.CREAM, HomeKit.CLAY]
	for i in 8:  # A good many cups.
		var a := i * 2.4
		HomeKit.cup(m, p + Vector3(cos(a) * r * 0.70, y, sin(a) * r * 0.70), glazes[i], 0.95 + 0.12 * sin(i * 2.0))
	HomeKit.cup(m, p + Vector3(cos(4.8) * r * 0.70, y + 0.10, sin(4.8) * r * 0.70), HomeKit.SEA.lightened(0.2), 0.9)
	# The pot, in its knitted jacket.
	var pot := p + Vector3(-0.02, y, 0.0)
	HomeKit.turned(m, pot, [[0.0, 0.0], [0.0, 0.08], [0.05, 0.125], [0.12, 0.13], [0.19, 0.08], [0.20, 0.0]], PAINT, 14)
	m.stuff = "knit"
	HomeKit.turned(m, pot, [[0.035, 0.125], [0.07, 0.143], [0.12, 0.143], [0.155, 0.115]], HomeKit.CORAL, 14)
	m.stuff = ""
	m.ball(pot + Vector3(0, 0.215, 0), 0.026, HomeKit.CREAM, 7, 5)
	m.tube([pot + Vector3(0.11, 0.08, 0.0), pot + Vector3(0.19, 0.11, 0), pot + Vector3(0.23, 0.19, 0)], [0.028, 0.020, 0.014], PAINT, 6, 5)
	m.tube([pot + Vector3(-0.11, 0.16, 0), pot + Vector3(-0.21, 0.15, 0), pot + Vector3(-0.19, 0.06, 0), pot + Vector3(-0.12, 0.05, 0)], [0.013, 0.013, 0.013, 0.013], PAINT, 5, 7)


## A small iron stove on three feet, with a kettle on it. Its pipe goes up to `top` and bends back into the earth.
static func stove(m: MeshKit, p: Vector3, top: float) -> void:
	m.stuff = "stone"
	m.box(p + Vector3(0, 0.03, 0.04), Vector3(0.86, 0.09, 0.70), Color("a99a88"), Vector3.ZERO, 0.015)
	m.stuff = "iron"
	var c := Color("51505c")
	for i in 3:
		var a := i * TAU / 3.0 + PI / 2.0
		m.stick(p + Vector3(cos(a) * 0.19, 0.06, sin(a) * 0.17), p + Vector3(cos(a) * 0.17, 0.22, sin(a) * 0.15), 0.028, HomeKit.IRON)
	HomeKit.turned(m, p, [[0.18, 0.0], [0.18, 0.20], [0.24, 0.27], [0.44, 0.29], [0.62, 0.25], [0.65, 0.29], [0.69, 0.29], [0.70, 0.0]], c, 16)
	m.tube([p + Vector3(0, 0.66, -0.12), p + Vector3(0, 1.4, -0.12), p + Vector3(0, top, -0.12)], [0.062, 0.062, 0.062], c, 9, 2)
	for y: float in [0.74, 1.35, 1.95]:
		HomeKit.turned(m, p + Vector3(0, y, -0.12), [[-0.03, 0.062], [-0.03, 0.078], [0.03, 0.078], [0.03, 0.062]], HomeKit.BRASS.darkened(0.2), 10)
	# The door, open a little on the fire.
	m.stuff = "smooth"
	m.glow = 1.0
	m.ball(p + Vector3(0, 0.42, 0.235), Vector3(0.145, 0.125, 0.05), Color("ff9a3c"), 12, 6)
	m.ball(p + Vector3(0, 0.385, 0.262), Vector3(0.08, 0.06, 0.035), Color("ffe08a"), 10, 5)
	_done(m)
	m.stuff = "iron"
	ring(m, p + Vector3(0, 0.42, 0.268), Vector3.RIGHT, Vector2.ONE * 0.150, 0.022, HomeKit.IRON, 14)
	# The kettle.
	var k := p + Vector3(0.09, 0.70, 0.07)
	HomeKit.turned(m, k, [[0.0, 0.0], [0.0, 0.10], [0.05, 0.12], [0.12, 0.09], [0.15, 0.03], [0.17, 0.03], [0.18, 0.0]], Color("c8603f"), 12)
	m.tube([k + Vector3(0.09, 0.06, 0.02), k + Vector3(0.16, 0.10, 0.03), k + Vector3(0.18, 0.15, 0.04)], [0.022, 0.015, 0.012], Color("c8603f"), 5, 4)
	m.tube([k + Vector3(-0.08, 0.11, 0), k + Vector3(-0.05, 0.23, 0), k + Vector3(0.05, 0.23, 0), k + Vector3(0.08, 0.11, 0)], [0.009, 0.011, 0.011, 0.009], HomeKit.IRON, 5, 8)
	m.stuff = ""


## Split logs in a neat pile, cut ends out. `p` is the middle of its foot.
static func firewood(m: MeshKit, p: Vector3) -> void:
	for row in 3:
		for i in 4 - row:
			var at := p + Vector3((i - (3 - row) * 0.5) * 0.17, 0.085 + row * 0.145, 0)
			m.tube([at + Vector3(0, 0, -0.17), at + Vector3(0, 0, 0.17)], [0.082, 0.080], m.vary(HomeKit.DARK_WOOD, 0.07), 7, 1)
			m.ball(at + Vector3(0, 0, 0.172), Vector3(0.066, 0.066, 0.008), m.vary(Color("e0c08c"), 0.05), 8, 3)


## Thick roots that come over the top of the wall and down it, holding on. `p` is on the floor at the foot of the wall,
## which lies behind it (towards -z).
static func roots(m: MeshKit, p: Vector3, top: float) -> void:
	for r: Array in [[-0.42, 0.10, 0.085], [-0.06, -0.14, 0.12], [0.30, 0.16, 0.075]]:
		var x: float = r[0]
		m.tube([p + Vector3(x * 0.6, top + 0.02, -0.50), p + Vector3(x * 0.8, top + 0.10, -0.12), p + Vector3(x, top * 0.72, 0.03), p + Vector3(x + r[1], top * 0.36, 0.02), p + Vector3(x + r[1] * 1.8, -0.05, 0.12)],
				[r[2] * 1.2, r[2] * 1.25, r[2], r[2] * 0.72, r[2] * 0.45], m.vary(ROOT, 0.05), 7, 14)
	m.tube([p + Vector3(-0.05, top * 0.74, 0.05), p + Vector3(0.06, top * 0.70, 0.20), p + Vector3(0.08, top * 0.75, 0.27)], [0.045, 0.032, 0.020], ROOT, 6, 5)
	m.tube([p + Vector3(-0.42, top * 0.5, 0.02), p + Vector3(-0.60, top * 0.34, 0.05), p + Vector3(-0.66, top * 0.16, 0.02)], [0.04, 0.025, 0.008], ROOT.lightened(0.05), 5, 6)


## A coat on a peg, hanging down from `at`: a broad yellow one with a turned-up collar.
static func coat(m: MeshKit, at: Vector3) -> void:
	var c := COAT
	m.stuff = "cloth"
	m.surf(16, 7, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var w: float = [0.05, 0.13, 0.215, 0.215, 0.225, 0.25, 0.28, 0.27][roundi(v * 7.0)]
		var fold := 1.0 + 0.10 * v * sin(a * 5.0)
		return at + Vector3(cos(a) * w * fold, -0.92 * v, sin(a) * 0.075 * (0.6 + v) * fold),
		func(u: float, v: float, _q: Vector3) -> Color: return c.darkened(0.22 * (0.5 + 0.5 * sin(u * TAU * 5.0 + PI)) * v), true)
	for side: float in [-1.0, 1.0]:
		m.tube([at + Vector3(side * 0.15, -0.16, 0), at + Vector3(side * 0.29, -0.42, 0.03), at + Vector3(side * 0.30, -0.66, 0.05)], [0.075, 0.068, 0.072], c.darkened(0.06), 7, 5)
	m.tube([at + Vector3(-0.11, -0.05, 0.05), at + Vector3(0, -0.12, 0.09), at + Vector3(0.11, -0.05, 0.05)], [0.045, 0.040, 0.045], COLLAR, 6, 6)
	m.stuff = "brass"
	for i in 3:
		m.ball(at + Vector3(0.02, -0.28 - 0.18 * i, 0.088 + 0.018 * i), 0.022, HomeKit.CREAM, 6, 4)
	m.stuff = ""


# --- The other rooms ----------------------------------------------------------------------------------------------------


## A round bed of dry grass, with a blanket folded on it and a cushion for a head.
static func bed(m: MeshKit, p: Vector3, r: float) -> void:
	m.stuff = "straw"
	for i in 3:
		var line := []
		var thick := []
		for j in 25:
			var a := j * TAU / 24.0
			var k := r - 0.13 - 0.03 * i + 0.02 * sin(a * 5.0 + i * 2.0)
			line.append(p + Vector3(cos(a) * k, 0.10 + 0.10 * i, sin(a) * k))
			thick.append(0.115 - 0.012 * i)
		m.tube(line, thick, m.vary(Color("d9b566").darkened(0.12 - 0.06 * i), 0.03), 6, 24)
	m.surf(20, 4, func(u: float, v: float) -> Vector3:
		return p + Vector3(cos(u * TAU) * (r - 0.12) * v, 0.24 + 0.05 * v * v + 0.012 * sin(u * 40.0 + v * 9.0), sin(u * TAU) * (r - 0.12) * v), Color("e6cb84"), true, false)
	m.stuff = ""
	for i in 34:
		var a := i * 2.4
		m.blade(p + Vector3(cos(a) * (r - 0.09), 0.26, sin(a) * (r - 0.09)), Vector3(cos(a + 0.9) * 0.15, 0.09, sin(a + 0.9) * 0.15), 0.014, Color("b98f45"), Color("f0dca0"), 0.2, 0.0)
	HomeKit.cushion(m, p + Vector3(-0.05, 0.25, -r * 0.44), Vector3(0.62, 0.17, 0.36), HomeKit.CREAM, HomeKit.CORAL)
	# The blanket, folded in three, stripes along the edge.
	var b := p + Vector3(0.06, 0.29, r * 0.26)
	for i in 3:
		HomeKit.cushion(m, b + Vector3(0.012 * i, 0.062 * i, -0.008 * i), Vector3(0.74 - 0.02 * i, 0.075, 0.46 - 0.02 * i), [PAINT, PAINT.lightened(0.10), PAINT][i], HomeKit.GOLD if i == 2 else null, 0.10)
	m.stuff = "knit"
	for x: float in [-0.20, 0.0, 0.20]:
		m.box(b + Vector3(x + 0.02, 0.198, -0.018), Vector3(0.055, 0.008, 0.36), HomeKit.GOLD if x == 0.0 else HomeKit.CORAL, Vector3(0, 0.10, 0), 0.0)
	m.stuff = ""


## A cut stump for a bedside table, with a candle, and a book left open face down.
static func stump(m: MeshKit, p: Vector3, high := 0.40) -> void:
	HomeKit.turned(m, p, [[-0.02, 0.24], [0.06, 0.20], [high * 0.8, 0.185], [high, 0.19]], HomeKit.DARK_WOOD, 12)
	m.ball(p + Vector3(0, high, 0), Vector3(0.186, 0.012, 0.186), Color("dcbc88"), 12, 4)
	HomeKit.turned(m, p + Vector3(0.05, high, -0.05), [[0.01, 0.0], [0.01, 0.06], [0.035, 0.07], [0.025, 0.03], [0.14, 0.027], [0.145, 0.0]], HomeKit.CREAM, 10)
	HomeKit.flame(m, p + Vector3(0.05, high + 0.145, -0.05), 0.10)
	for side: float in [-1.0, 1.0]:
		m.box(p + Vector3(-0.05 + side * 0.045, high + 0.035, 0.09), Vector3(0.10, 0.012, 0.15), HomeKit.CORAL, Vector3(0, 0.3, -side * 0.45), 0.0)


## Shelves against a wall behind them, `wide` along x: jars in rows, everything facing the front.
static func shelves(m: MeshKit, p: Vector3, wide: float) -> void:
	var c := HomeKit.WOOD
	for x: float in [-1.0, 0.0, 1.0]:
		m.stuff = "wood"
		m.box(p + Vector3(x * (wide * 0.5 - 0.03), 0.80, 0), Vector3(0.055, 1.60, 0.34), m.vary(c.darkened(0.08), 0.03), Vector3.ZERO, 0.008)
	for i in 4:
		m.box(p + Vector3(0, 0.10 + 0.47 * i, 0.0), Vector3(wide + 0.06, 0.045, 0.38), m.vary(c, 0.04), Vector3.ZERO, 0.006)
	m.stuff = ""
	var fills := [Color("d9a441"), Color("8d5a3a"), Color("7f9a4a"), Color("e8d6a0"), Color("b5503c"), Color("5a4a56")]
	var count := int(wide / 0.235)
	for shelf in 4:
		var y := 0.123 + 0.47 * shelf
		for i in count:
			var x := (i - (count - 1) * 0.5) * (wide - 0.24) / (count - 1)
			if absf(x) < 0.10 and shelf < 3:  # The upright is there.
				continue
			var at := p + Vector3(x, y, 0.045)
			if shelf == 0:
				turnip(m, at + Vector3(0, 0.085, 0), 0.085, i)
			elif (shelf + i) % 4 == 3:
				HomeKit.turned(m, at, [[0.0, 0.0], [0.0, 0.055], [0.06, 0.085], [0.13, 0.08], [0.17, 0.05], [0.19, 0.058], [0.19, 0.0]], [HomeKit.CLAY, PAINT, HomeKit.CREAM][i % 3], 10)
			else:
				jar(m, at, fills[(i * 5 + shelf * 2) % 6])


## A jar of seeds: a cloth lid tied down, and a label that faces the front.
static func jar(m: MeshKit, at: Vector3, fill: Color) -> void:
	m.stuff = "smooth"
	HomeKit.turned(m, at, [[0.0, 0.0], [0.0, 0.072], [0.02, 0.078], [0.15, 0.078], [0.185, 0.062]], fill, 10)
	m.stuff = "cloth"
	HomeKit.turned(m, at, [[0.172, 0.082], [0.195, 0.070], [0.215, 0.060], [0.220, 0.0]], HomeKit.CANVAS.lerp(HomeKit.CORAL, 0.75 if fill.g > 0.55 else 0.0), 10)
	m.stuff = ""
	m.box(at + Vector3(0, 0.085, 0.077), Vector3(0.075, 0.055, 0.008), HomeKit.CREAM, Vector3.ZERO, 0.0)


## A root with a round white belly and a pink shoulder. Probably a turnip.
static func turnip(m: MeshKit, at: Vector3, r: float, which := 0) -> void:
	m.stuff = "smooth"
	m.ball(at, Vector3(r, r * 0.95, r), func(_u: float, _v: float, q: Vector3) -> Color:
		return Color("f1e6cf").lerp(Color("b0567c") if which % 3 else Color("d98a3c"), smoothstep(-0.1, 0.65, (q.y - at.y) / r)), 9, 7)
	m.tube([at - Vector3(0, r * 0.8, 0), at - Vector3(-0.01, r * 1.05, 0)], [r * 0.25, 0.006], Color("e6d6b8"), 5, 2)
	m.stuff = ""
	for i in 4:
		var a := i * TAU / 4.0 + which
		m.blade(at + Vector3(0, r * 0.85, 0), Vector3(cos(a) * 0.6, 1.0, sin(a) * 0.6) * r * 1.1, r * 0.22, Color("5f8a4a"), Color("a9c26a"), 0.2, 0.0)


## A basket with a heap of roots in it.
static func basket(m: MeshKit, p: Vector3, r: float, roots_in := 7) -> void:
	m.stuff = "wicker"
	HomeKit.turned(m, p, [[0.0, 0.0], [0.0, r * 0.75], [0.12, r * 0.92], [0.26, r], [0.29, r * 1.03], [0.28, r * 0.9], [0.18, r * 0.82], [0.18, 0.0]], Color("c9a064"), 16)
	m.stuff = ""
	for i in roots_in:
		var a := i * 2.4
		var k := r * 0.62 * sqrt(i / float(roots_in))
		turnip(m, p + Vector3(cos(a) * k, 0.29 + 0.05 * (1.0 - k / r), sin(a) * k), 0.085, i)


## A bunch hung up to dry, head down, from `at`.
static func bunch(m: MeshKit, at: Vector3, color: Color) -> void:
	m.stick(at, at - Vector3(0, 0.12, 0), 0.008, HomeKit.ROPE, 4)
	for i in 9:
		var a := i * 2.4
		m.blade(at - Vector3(0, 0.10, 0), Vector3(cos(a) * 0.13, -0.38 - 0.05 * (i % 3), sin(a) * 0.13), 0.026, Color("8f9a58"), color, 0.0, 0.0)
	m.ball(at - Vector3(0, 0.12, 0), Vector3(0.032, 0.022, 0.032), HomeKit.ROPE, 6, 4)


## Soft stuff heaped up and sat in: wool, down, half a scarf, a sock.
static func heap(m: MeshKit, p: Vector3, r: float) -> void:
	var cloths := [Color("a9b4b0"), HomeKit.PLUM, Color("e8dcc4"), Color("6f8fa0"), HomeKit.CORAL, Color("cfae78"), Color("8a9a70")]
	for i in 11:
		var a := i * TAU / 11.0
		var k := r * (0.72 + 0.07 * sin(i * 2.3))
		m.stuff = ["knit", "cloth", "feather"][i % 3]
		m.ball(p + Vector3(cos(a) * k, 0.11 + 0.03 * sin(i * 1.7), sin(a) * k), Vector3(0.24, 0.13 + 0.03 * (i % 2), 0.17), m.vary(cloths[i % 7], 0.04), 9, 6, 0.14)
	m.stuff = "feather"
	m.surf(16, 3, func(u: float, v: float) -> Vector3:
		return p + Vector3(cos(u * TAU) * r * 0.72 * v, 0.07 + 0.09 * v * v + 0.015 * sin(u * 31.0), sin(u * TAU) * r * 0.72 * v), Color("efe4d0"), true, false)
	m.stuff = "knit"
	m.tube([p + Vector3(-r * 0.2, 0.18, r * 0.2), p + Vector3(r * 0.45, 0.27, r * 0.42), p + Vector3(r * 0.95, 0.20, r * 0.30), p + Vector3(r * 1.02, 0.03, r * 0.62)], [0.05, 0.06, 0.055, 0.05], func(_u: float, v: float, _q: Vector3) -> Color:
		return HomeKit.SEA if fmod(v * 9.0, 2.0) < 1.0 else HomeKit.CREAM, 6, 18)
	m.stuff = ""
	for i in 12:
		var a := i * 2.4
		m.blade(p + Vector3(cos(a) * r * 0.75, 0.17, sin(a) * r * 0.75), Vector3(cos(a + 0.7) * 0.10, 0.10, sin(a + 0.7) * 0.10), 0.022, Color("cfd2cc"), Color("fbf7ee"), 0.4, 0.0)


## A narrow ledge along the wall behind it, `at` being the middle of its top, with what has been put on it.
static func ledge(m: MeshKit, at: Vector3, wide: float) -> void:
	m.stuff = "wood"
	m.box(at + Vector3(0, -0.03, -0.01), Vector3(wide, 0.06, 0.20), Color("9a8468"), Vector3(0, 0, 0.018), 0.012)
	m.stuff = ""
	for x: float in [-0.38, 0.38]:
		m.stick(at + Vector3(x * wide, -0.05, 0.05), at + Vector3(x * wide, -0.22, -0.09), 0.022, HomeKit.DARK_WOOD)
	# A teaspoon on its back.
	m.stuff = "brass"
	var silver := Color("e6e6ea")
	m.ball(at + Vector3(-0.36, 0.02, 0.02), Vector3(0.052, 0.016, 0.036), silver, 9, 5)
	m.tube([at + Vector3(-0.32, 0.022, 0.02), at + Vector3(-0.22, 0.03, 0.0), at + Vector3(-0.13, 0.014, -0.01)], [0.008, 0.008, 0.014], silver, 5, 5)
	# A key, stood up against the wall.
	ring(m, at + Vector3(0.0, 0.19, -0.03), Vector3.RIGHT, Vector2.ONE * 0.042, 0.012, HomeKit.BRASS, 10)
	m.stuff = "brass"
	m.stick(at + Vector3(0, 0.15, -0.03), at + Vector3(0.01, 0.0, 0.0), 0.012, HomeKit.BRASS, 6)
	for y: float in [0.025, 0.055]:
		m.box(at + Vector3(0.032, y, -0.008), Vector3(0.045, 0.016, 0.014), HomeKit.BRASS, Vector3.ZERO, 0.0)
	# Blue glass, worn smooth, and a smaller green one.
	m.stuff = "smooth"
	m.glow = -0.25
	m.ball(at + Vector3(0.17, 0.045, 0.01), Vector3(0.062, 0.045, 0.040), Color("2c7fd0"), 7, 5, 0.12)
	m.ball(at + Vector3(0.27, 0.026, 0.035), Vector3(0.036, 0.026, 0.030), Color("4fb58a"), 7, 5, 0.12)
	_done(m)
	m.stuff = "brass"
	m.ball(at + Vector3(0.38, 0.035, 0.0), 0.036, Color("f0c050"), 8, 6)  # A bell without its string.
	for i in 3:  # Buttons.
		m.ball(at + Vector3(-0.05 + 0.03 * i, 0.012 + 0.008 * i, 0.055), Vector3(0.024, 0.008, 0.024), [HomeKit.CORAL, HomeKit.CREAM, PAINT][i], 8, 4)
	m.stuff = ""


## Fresh earth, heaped up and patted down flat with the back of a spade.
static func mound(m: MeshKit, p: Vector3, half: Vector3) -> void:
	_matt(m)
	m.surf(22, 7, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k: float = [1.12, 1.0, 0.92, 0.80, 0.64, 0.44, 0.22, 0.0][roundi(v * 7.0)]
		var y: float = [-0.03, 0.10, 0.36, 0.66, 0.86, 0.95, 0.98, 0.98][roundi(v * 7.0)]
		var wave := 1.0 + 0.06 * sin(a * 3.0 + 1.0) + 0.04 * sin(a * 7.0) * (1.0 - v)
		return p + Vector3(cos(a) * half.x * k * wave, y * half.y * (1.0 + 0.03 * sin(a * 2.0)), sin(a) * half.z * k * wave),
		func(u: float, v: float, _q: Vector3) -> Color: return Color("8a5b3c").lerp(Color("b98457"), smoothstep(0.1, 0.8, v)).darkened(0.05 * sin(u * 40.0)), true)
	for i in 9:
		var a := i * 2.4
		m.ball(p + Vector3(cos(a) * half.x * 1.10, 0.03, sin(a) * half.z * 1.10), Vector3.ONE * m.rng.randf_range(0.035, 0.07), m.vary(Color("9a6a48"), 0.06), 6, 4, 0.15)
	_done(m)


## A long-handled spade standing with its blade at `foot` and its grip at `top`.
static func spade(m: MeshKit, foot: Vector3, top: Vector3) -> void:
	var d := (top - foot).normalized()
	var side := d.cross(Vector3.BACK).normalized()
	m.stick(foot + d * 0.26, top, 0.024, HomeKit.WOOD.lightened(0.1), 7)
	m.stick(top - side * 0.09, top + side * 0.09, 0.024, HomeKit.CORAL, 7)
	m.stuff = "iron"
	m.surf(6, 5, func(u: float, v: float) -> Vector3:
		var w: float = [0.02, 0.09, 0.115, 0.12, 0.12, 0.03][roundi(v * 5.0)]
		return foot + d * 0.32 * v + side * (u - 0.5) * 2.0 * w + Vector3(0, 0, 0.03 * sin(u * PI) + 0.01), Color("8f98a2"), false, false)
	m.stuff = ""


static func pick(m: MeshKit, foot: Vector3, top: Vector3) -> void:
	var d := (top - foot).normalized()
	var side := d.cross(Vector3.BACK).normalized()
	m.stick(foot, top, 0.027, HomeKit.WOOD, 7)
	m.stuff = "iron"
	m.tube([top - side * 0.34 - d * 0.12, top - side * 0.15, top, top + side * 0.15, top + side * 0.32 - d * 0.10], [0.006, 0.032, 0.045, 0.034, 0.022], Color("7f8893"), 6, 12)
	m.stuff = ""


## A barrow with some earth in it, its wheel towards `turn`.
static func barrow(m: MeshKit, p: Vector3, turn: float) -> void:
	var b := Basis(Vector3.UP, turn)
	var at := func(x: float, y: float, z: float) -> Vector3: return p + b * Vector3(x, y, z)
	m.stuff = "wood"
	for side: float in [-1.0, 1.0]:
		HomeKit.plank(m, at.call(0.44, 0.20, side * 0.10), at.call(-0.56, 0.40, side * 0.25), 0.05, 0.05, HomeKit.WOOD)
		HomeKit.plank(m, at.call(-0.20, 0.30, side * 0.20), at.call(-0.24, 0.0, side * 0.23), 0.05, 0.05, HomeKit.DARK_WOOD, Vector3.RIGHT)
	m.surf(12, 3, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := pow(pow(absf(cos(a)), 5.0) + pow(absf(sin(a)), 5.0), -0.2)
		var w: float = [0.0, 0.72, 1.0, 0.93][roundi(v * 3.0)]
		return at.call(cos(a) * k * 0.34 * w - 0.02, [0.32, 0.32, 0.56, 0.56][roundi(v * 3.0)], sin(a) * k * 0.25 * w), PAINT, true)
	_matt(m)
	m.ball(at.call(-0.02, 0.53, 0.0), b * Vector3(0.0, 0.0, 0.0) + Vector3(0.27, 0.15, 0.24), Color("9a6a48"), 10, 6, 0.08)
	_done(m)
	var wheel: Vector3 = at.call(0.46, 0.17, 0)
	ring(m, wheel, b * Vector3.RIGHT, Vector2.ONE * 0.15, 0.028, HomeKit.IRON, 14)
	for i in 3:
		var a := i * PI / 3.0
		var o := b * Vector3(cos(a) * 0.15, sin(a) * 0.15, 0)
		m.stick(wheel - o, wheel + o, 0.012, HomeKit.DARK_WOOD, 4)


# --- The hill from outside ----------------------------------------------------------------------------------------------


## The way in, seen from the front: a round frame at `p` (its foot, on the ground), a deep brow of turf round it, and
## the passage behind, with a light on in there. `r` is how wide the hole is from its middle, which is `up` above the ground.
static func front(m: MeshKit, p: Vector3, r: float, up: float) -> void:
	var c := p + Vector3(0, up, 0)
	var low := -asin(clampf((up + 0.05) / r, -1.0, 1.0))  # Where the ring goes into the ground.
	_matt(m)
	m.surf(22, 5, func(u: float, v: float) -> Vector3:
		var a := lerpf(low, PI - low, u)
		var k := roundi(v * 5.0)
		return c + Vector3(cos(a) * r, sin(a) * r, 0.0) - Vector3(0, 0, [0.0, 0.3, 0.7, 1.2, 1.7, 2.2][k]) + Vector3(0, 0.02 * sin(k * 2.0 + u * 9.0), 0),
		func(_u: float, v: float, _q: Vector3) -> Color: return Color("8a5b3c").lerp(Color("3a241c"), v), false, false)
	m.surf(4, 4, func(u: float, v: float) -> Vector3:
		return p + Vector3((u - 0.5) * 2.0 * r, 0.004, 0.12 - 2.35 * v), func(_u: float, v: float, _q: Vector3) -> Color: return Color("c4996a").lerp(Color("5a3a2a"), v), false, false)
	m.surf(18, 3, func(u: float, v: float) -> Vector3:
		return c + Vector3(cos(u * TAU) * r * 1.08 * v, sin(u * TAU) * r * 1.08 * v, -2.15), func(_u: float, v: float, _q: Vector3) -> Color: return Color("f0b060").lerp(Color("4a2c20"), smoothstep(0.0, 0.8, v)), true, false)
	# The brow: a roll of turf that comes out over the frame.
	m.stuff = "grass"
	m.surf(26, 6, func(u: float, v: float) -> Vector3:
		var a := lerpf(low - 0.02, PI - low + 0.02, u)
		var k := roundi(v * 6.0)
		var wave := 1.0 + 0.03 * sin(a * 7.0) + 0.02 * sin(a * 13.0 + 1.0)
		var high := 0.75 + 0.25 * maxf(0.0, sin(a))
		var out: float = r + 0.04 + [0.0, 0.02, 0.15, 0.31, 0.40, 0.42, 0.36][k] * wave * high
		var z: float = [-0.06, 0.09, 0.17, 0.10, -0.15, -0.55, -1.25][k]
		return c + Vector3(cos(a) * out, sin(a) * out, z),
		func(u: float, v: float, _q: Vector3) -> Color: return Color("7a6a3a").lerp(TURF.lerp(TURF_DARK, 0.25 + 0.2 * sin(u * 23.0)), smoothstep(0.05, 0.4, v)), false, false)
	_done(m)
	for i in 44:  # Grass hanging over the edge of it.
		var a := lerpf(0.0, PI, (i + 0.5) / 44.0) + 0.02 * sin(i * 5.0)
		var o := Vector3(cos(a), sin(a), 0)
		var at := c + o * (r + 0.13 + 0.12 * absf(sin(i * 1.9))) + Vector3(0, 0, 0.13)
		m.blade(at, o * 0.13 + Vector3(0, 0.07 - 0.10 * absf(sin(i * 3.1)), 0.08), 0.022, TURF_DARK, m.vary(Color("ecd894"), 0.05), 0.3, 0.02)
	ring(m, c + Vector3(0, 0, 0.03), Vector3.RIGHT, Vector2.ONE * (r + 0.01), 0.070, TIMBER.lightened(0.10), 30)
	# The door itself, folded back against the hill.
	var was := m.xf
	m.xf = was * Transform3D(Basis(Vector3.UP, 0.05) * Basis(Vector3.RIGHT, -0.10), p + Vector3(r + 0.28, 0.02, 0.20))
	leaf(m, Vector2.ONE * r * 0.93, r * 0.93, PAINT)
	m.xf = was
	m.stuff = "stone"
	m.box(p + Vector3(0, 0.0, 0.10), Vector3(1.7, 0.05, 0.34), Color("c3b299"), Vector3(0, 0.01, 0), 0.012)
	m.stuff = "wicker"
	m.box(p + Vector3(0.06, 0.012, 0.52), Vector3(1.05, 0.03, 0.44), Color("b98a4e"), Vector3(0, 0.06, 0), 0.004)
	m.stuff = "cloth"
	for x: float in [-1.0, 1.0]:
		m.box(p + Vector3(0.06 + x * 0.44, 0.014, 0.52 - x * 0.026), Vector3(0.07, 0.032, 0.43), HomeKit.CORAL, Vector3(0, 0.06, 0), 0.0)
	m.stuff = ""


## The end of a stovepipe, with its hat on.
static func chimney(m: MeshKit, at: Vector3, high: float) -> void:
	m.stuff = "iron"
	var c := Color("5a5966")
	m.tube([at - Vector3(0, 0.4, 0), at + Vector3(0.02, high * 0.5, 0), at + Vector3(0.05, high, 0)], [0.10, 0.10, 0.10], c, 10, 3)
	HomeKit.turned(m, at + Vector3(0.05, high, 0), [[0.10, 0.0], [0.10, 0.20], [0.13, 0.19], [0.24, 0.0]], Color("c8603f"), 12)
	for i in 3:
		var a := i * TAU / 3.0
		m.stick(at + Vector3(0.05 + cos(a) * 0.09, high - 0.02, sin(a) * 0.09), at + Vector3(0.05 + cos(a) * 0.11, high + 0.12, sin(a) * 0.11), 0.012, c, 4)
	HomeKit.turned(m, at + Vector3(0.01, high * 0.35, 0), [[-0.04, 0.10], [-0.04, 0.12], [0.04, 0.12], [0.04, 0.10]], HomeKit.BRASS.darkened(0.2), 10)
	m.stuff = ""


## A few small stones and threads of root in the top of the uncut earth.
static func crumbs(m: MeshKit, at: Vector3) -> void:
	for i in 3:
		var a := m.rng.randf() * TAU
		var s := m.rng.randf_range(0.04, 0.11)
		m.stuff = "stone"
		m.ball(at + Vector3(cos(a) * 0.28 * i, s * 0.2, sin(a) * 0.28 * i), Vector3(s * 1.2, s * 0.7, s), m.vary(Color("cdb999"), 0.06), 7, 4, 0.08)
	m.stuff = ""
	var a := m.rng.randf() * TAU
	var d := Vector3(cos(a), 0, sin(a))
	var side := Vector3(-d.z, 0, d.x)
	m.tube([at - d * 0.45 - Vector3(0, 0.03, 0), at - d * 0.15 + side * 0.10 + Vector3(0, 0.015, 0), at + d * 0.2 - side * 0.08 + Vector3(0, 0.015, 0), at + d * 0.55 - Vector3(0, 0.03, 0)], [0.012, 0.026, 0.020, 0.006], ROOT.lightened(0.12), 5, 9)
