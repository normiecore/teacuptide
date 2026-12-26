extends RefCounted
## Things to sit and lie on. See FurnitureModels for what these constants mean.

const HEIGHT := {"log_stool": 0.48, "floor_cushion": 0.30, "deck_chair": 1.08, "parasol": 2.20, "rocking_chair": 1.20, "rope_swing": 2.30, "swing_bench": 2.10,
	"bath_tub": 0.88, "hanging_chair": 2.14, "arbour": 2.25}
const SEATS := {
	"log_stool": [[Vector3(0, 0.23, 0.10), 0.0, "sit"]],
	"floor_cushion": [[Vector3(0, 0.00, 0.02), 0.0, "floor"]],
	"deck_chair": [[Vector3(0, 0.055, 0.11), 0.0, "floor"]],
	"parasol": [[Vector3(0.38, 0.25, 0.80), 0.0, "lie"]],
	"rocking_chair": [[Vector3(0, 0.18, 0.15), 0.0, "sit"]],
	"rope_swing": [[Vector3(0, 0.18, 0.09), 0.0, "sit"]],
	"swing_bench": [[Vector3(-0.27, 0.175, 0.13), 0.0, "sit"], [Vector3(0.27, 0.175, 0.13), 0.0, "sit"]],
	"hanging_chair": [[Vector3(0, 0.145, 0.255), 0.0, "sit"]],
}
const UNDER := {"log_stool": [0.44, 0.44, 0.82], "floor_cushion": [0.52, 0.50, 0.75], "deck_chair": [0.48, 0.50, 0.62],
	"parasol": [[0.0, 0.0, 1.05, 1.05, 0.34], [-0.50, -0.12, 0.30, 0.30, 0.75], [0.38, -0.02, 0.46, 0.92, 0.45]],
	"rocking_chair": [0.50, 0.50, 0.70], "rope_swing": [[-0.84, 0.0, 0.26, 0.26, 0.8], [0.84, 0.0, 0.26, 0.26, 0.8], [0.0, 0.0, 0.62, 0.34, 0.42]], "swing_bench": [[-0.90, 0.0, 0.12, 0.46, 0.7], [0.90, 0.0, 0.12, 0.46, 0.7], [0.0, 0.0, 0.82, 0.34, 0.45]],
	"bath_tub": [1.02, 0.56, 0.85], "hanging_chair": [0.52, 0.52, 0.72]}
const TOUCH := {"swing_bench": [Vector3(-0.35, 0.45, 0), Vector3(0.35, 0.45, 0), Vector3(-0.80, 1.2, -0.16), Vector3(0.80, 1.2, -0.16), Vector3(-0.94, 1.0, 0), Vector3(0.94, 1.0, 0)],
	"rope_swing": [Vector3(0, 0.45, 0), Vector3(-0.60, 1.2, 0), Vector3(0.60, 1.2, 0), Vector3(-0.86, 1.0, 0), Vector3(0.84, 1.0, 0)],
	"parasol": [Vector3(0.38, 0.05, 0.3), Vector3(0.38, 0.05, -0.4), Vector3(-0.05, 1.95, 0), Vector3(-0.35, 0.6, -0.1)]}
const PAINT := {"floor_cushion": HomeKit.CORAL, "deck_chair": HomeKit.CORAL, "parasol": HomeKit.CORAL, "rocking_chair": HomeKit.CORAL,
	"rope_swing": HomeKit.CORAL, "swing_bench": HomeKit.CORAL, "bath_tub": HomeKit.CORAL, "hanging_chair": HomeKit.CORAL}
const MOVES := {"rocking_chair": {"chair": Vector3(0, 1.13, 0)}, "rope_swing": {"swing": Vector3(0, 2.05, 0)}, "swing_bench": {"swing": Vector3(0, 1.96, 0)},
	"hanging_chair": {"egg": Vector3(0, 2.02, 0)}, "arbour": {"swing": Vector3(0, 2.08, 0)}}
const MATTER := {"log_stool": "wood", "floor_cushion": "cloth", "deck_chair": "wood", "parasol": "cloth", "rocking_chair": "wood",
	"rope_swing": "wood", "swing_bench": "wood", "bath_tub": "wood", "hanging_chair": "cloth"}
## Where somebody sits in the bath. Not among SEATS: they are in the foam up to the neck, which is what foam is for.
const IN_BATH := [Vector3(0.30, -0.15, 0), -PI * 0.5, "floor"]


## A bath whose towel is wet stands there without it.
static func drawn(thing: Dictionary, sim: Sim) -> String:
	return Linen.drawn(sim, thing, ObjectModels.shown_as(thing.id, sim.is_on(thing)))


## A round sawn off a washed-up trunk, bark on the outside and rings on top.
static func _log_stool(m: MeshKit) -> void:
	var bark := Color("7f624c")
	var cut := Color("e0c79c")
	m.part(1, "set")
	m.surf(26, 12, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var ridge := 1.0 + 0.030 * sin(a * 7.0 + 1.0) + 0.018 * sin(a * 13.0)
		if v < 0.62:  # The bark, a little wider at its foot.
			var t := v / 0.62
			var r := (0.325 - 0.040 * t + 0.03 * pow(1.0 - t, 4.0)) * ridge
			return Vector3(cos(a) * r, 0.44 * t, sin(a) * r)
		var k := 1.0 - (v - 0.62) / 0.38
		return Vector3(cos(a) * 0.285 * k * lerpf(1.0, ridge, k), 0.44 + 0.022 * (1.0 - pow(k, 6.0)), sin(a) * 0.285 * k * lerpf(1.0, ridge, k)),
		func(u: float, v: float, p: Vector3) -> Color:
			if v < 0.60:
				return m.vary(bark.lerp(Color("5f4838"), 0.5 + 0.5 * sin(u * TAU * 13.0)), 0.03)
			var ring := 0.5 + 0.5 * sin(Vector2(p.x - 0.02, p.z).length() * 95.0)
			return cut.lerp(Color("c39b67"), 0.55 * ring), true)
	m.part(2, "hang")  # Where a branch was, and some moss on the damp side.
	m.ball(Vector3(-0.29, 0.20, 0.12), Vector3(0.05, 0.06, 0.06), Color("c9a77a"), 8, 5)
	for i in 5:
		m.ball(Vector3(0.24 + 0.05 * sin(i * 2.0), 0.05 + 0.035 * i, 0.17 - 0.05 * i), Vector3(0.055, 0.03, 0.055), m.vary(Color("7f9a5a"), 0.05), 7, 4, 0.12)


## A big stuffed cushion for the ground, piped round the edge and buttoned in the middle.
static func _floor_cushion(m: MeshKit) -> void:
	m.part(1, "shape")
	HomeKit.cushion(m, Vector3.ZERO, Vector3(0.82, 0.24, 0.78), HomeKit.CORAL, HomeKit.CREAM)
	m.part(2, "hang")
	m.ball(Vector3(0, 0.228, 0), Vector3(0.045, 0.022, 0.045), HomeKit.CREAM, 9, 5)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:  # A tassel at each corner.
		var at := Vector3(s.x * 0.345, 0.11, s.y * 0.325)
		m.ball(at, 0.028, HomeKit.GOLD, 7, 5)
		m.tube([at, at + Vector3(s.x * 0.05, -0.045, s.y * 0.05), at + Vector3(s.x * 0.07, -0.095, s.y * 0.07)], [0.016, 0.024, 0.030], HomeKit.GOLD, 7, 3)


## A striped cloth along a line of points, `half` wide each side of the middle, with a back of its own. Each stripe keeps a clean edge.
static func _cloth(m: MeshKit, path: Array, middle: float, half: float, thick: float, stripes: Array, rows := 12) -> void:
	m.stuff = "cloth"
	var across := []  # Where along x each column is, and in which stripe.
	for i in stripes.size():
		across.append([lerpf(-half, half, (i + 0.004) / stripes.size()), i])
		across.append([lerpf(-half, half, (i + 0.996) / stripes.size()), i])
	var count := across.size() * 2
	var at := func(v: float) -> Vector3:
		var x := clampf(v, 0.0, 1.0) * (path.size() - 1)
		var i := mini(int(x), path.size() - 2)
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		return a.cubic_interpolate(b, path[i - 1] if i > 0 else a * 2.0 - b, path[i + 2] if i + 2 < path.size() else b * 2.0 - a, x - i)
	var column := func(u: float) -> int:
		var k := roundi(u * count) % count
		return k if k < across.size() else count - 1 - k
	m.surf(count, rows, func(u: float, v: float) -> Vector3:
		var top := roundi(u * count) % count < across.size()
		var along: Vector3 = (at.call(v + 0.03) - at.call(v - 0.03)).normalized()
		var out := along.cross(Vector3.RIGHT)
		return at.call(v) + Vector3(middle + across[column.call(u)][0], 0, 0) + out * (thick * (0.5 if top else -0.5)),
		func(u: float, _v: float, _p: Vector3) -> Color:
			return stripes[across[column.call(u)][1]], true)
	m.stuff = ""


## A deck chair: two frames that cross, and a length of striped canvas slung between them.
static func _deck_chair(m: MeshKit) -> void:
	var wood := Color("c08a52")
	m.part(1, "post")
	for s: float in [-1.0, 1.0]:  # The long frame, from the ground in front up to the head.
		m.tube([Vector3(s * 0.43, 0.03, 0.42), Vector3(s * 0.43, 0.54, -0.02), Vector3(s * 0.43, 1.03, -0.44)], [0.030, 0.032, 0.030], m.vary(wood, 0.03), 7, 4)
	m.part(2, "post")
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.36, 0.03, -0.44), Vector3(s * 0.36, 0.20, -0.02), Vector3(s * 0.36, 0.31, 0.42)], [0.028, 0.030, 0.028], m.vary(wood.darkened(0.10), 0.03), 7, 4)
		m.ball(Vector3(s * 0.40, 0.245, 0.10), Vector3(0.075, 0.028, 0.028), HomeKit.BRASS, 7, 5)
	m.part(3, "lay")
	m.stick(Vector3(-0.45, 1.03, -0.44), Vector3(0.45, 1.03, -0.44), 0.032, wood, 8)
	m.stick(Vector3(-0.40, 0.305, 0.42), Vector3(0.40, 0.305, 0.42), 0.030, wood, 8)
	m.stick(Vector3(-0.38, 0.05, -0.43), Vector3(0.38, 0.05, -0.43), 0.026, wood.darkened(0.10), 7)
	m.part(4, "drape")
	var a := HomeKit.CORAL
	var b := HomeKit.CANVAS
	_cloth(m, [Vector3(0, 1.065, -0.455), Vector3(0, 0.72, -0.43), Vector3(0, 0.40, -0.30), Vector3(0, 0.275, -0.06), Vector3(0, 0.285, 0.20), Vector3(0, 0.340, 0.43)], 0.0, 0.325, 0.024, [a, b, a, b, a, b, a], 14)


## A tall striped shade on a leaning pole, and a mat beside it for lying on.
static func _parasol(m: MeshKit) -> void:
	m.part(1, "set")
	HomeKit.turned(m, Vector3(-0.50, 0, -0.12), [[0.0, 0.24], [0.05, 0.27], [0.12, 0.24], [0.17, 0.12], [0.20, 0.07], [0.20, 0.0]], HomeKit.STONE, 16)
	m.part(2, "drape")
	_cloth(m, [Vector3(0, 0.035, 0.84), Vector3(0, 0.030, 0.3), Vector3(0, 0.030, -0.3), Vector3(0, 0.035, -0.88)], 0.38, 0.41, 0.022,
			[HomeKit.GOLD, HomeKit.CREAM, HomeKit.GOLD, HomeKit.CREAM, HomeKit.GOLD], 6)
	for z: float in [0.86, -0.90]:  # The fringe.
		for i in 9:
			m.ball(Vector3(0.38 + (i - 4) * 0.093, 0.028, z), Vector3(0.020, 0.014, 0.045), HomeKit.CREAM, 6, 4)
	var foot := Vector3(-0.50, 0.15, -0.12)
	var top := Vector3(-0.02, 2.02, 0.0)
	m.part(3, "post")
	m.stick(foot, top, 0.036, Color("efe3cc"), 9)
	m.tube([foot.lerp(top, 0.30), foot.lerp(top, 0.345)], [0.048, 0.048], HomeKit.BRASS, 9, 1)
	m.part(4, "drape")
	var up := (top - foot).normalized()
	var tilt := Basis(Quaternion(Vector3.UP, up))
	const RIBS := 10
	var columns := []  # Three points to a panel, the last nearly on the first of the next.
	for i in RIBS:
		for k: float in [0.004, 0.33, 0.67, 0.996]:
			columns.append([i, k])
	var count := columns.size()
	m.surf(count, 9, func(u: float, v: float) -> Vector3:
		var c: Array = columns[roundi(u * count) % count]
		var a: float = (c[0] + c[1]) * TAU / RIBS
		var slack := sin(c[1] * PI)
		var rows := [[0.0, 0.14], [0.30, 0.095], [0.60, -0.015], [0.84, -0.165], [0.945, -0.27], [0.935, -0.385], [0.915, -0.38], [0.915, -0.27], [0.60, -0.06], [0.0, 0.08]]
		var j := roundi(v * 9)
		var r: float = rows[j][0] * (1.0 - 0.030 * slack)
		var y: float = rows[j][1] - 0.022 * slack * float(j in [2, 3, 8]) - (0.055 * slack - 0.03 if j in [5, 6] else 0.0)
		return top + tilt * Vector3(cos(a) * r * 0.98, y, sin(a) * r * 0.98), func(u: float, v: float, _p: Vector3) -> Color:
			var c: Color = HomeKit.CORAL if columns[roundi(u * count) % count][0] % 2 == 0 else HomeKit.CANVAS
			return c if v < 0.6 else c.darkened(0.10), true)
	m.part(5, "hang")
	m.ball(top + up * 0.17, Vector3(0.05, 0.06, 0.05), HomeKit.GOLD, 9, 6)
	m.ball(Vector3(-0.78, 0.045, 0.52), Vector3(0.10, 0.05, 0.085), Color("ef9a78"), 10, 6, 0.06)  # Somebody's shell.
	m.ball(Vector3(-0.60, 0.035, 0.66), Vector3(0.055, 0.035, 0.05), HomeKit.CREAM, 8, 5, 0.06)


## The mat a rocking chair stands on, so that it doesn't wear the lawn.
static func _rocking_chair(m: MeshKit) -> void:
	m.part(1, "drape")
	var rows := [[0.0, 0.030], [0.225, 0.031], [0.235, 0.031], [0.345, 0.031], [0.355, 0.031], [0.465, 0.030], [0.485, 0.016], [0.47, 0.0]]
	m.surf(22, 7, func(u: float, v: float) -> Vector3:
		var row: Array = rows[roundi(v * 7)]
		return Vector3(cos(u * TAU) * row[0], row[1], sin(u * TAU) * row[0]), func(_u: float, v: float, _p: Vector3) -> Color:
			return HomeKit.CREAM if roundi(v * 7) in [2, 3] else HomeKit.SEA, true)


## All of the chair, since all of it rocks. The runners are part of a circle about its pivot.
static func _rocking_chair__chair(m: MeshKit) -> void:
	var wood := Color("a9713f")
	var dark := Color("8a5a35")
	m.part(1, "set")
	for s: float in [-1.0, 1.0]:
		m.tube(range(9).map(func(i: int) -> Vector3:
			var a := lerpf(-0.43, 0.42, i / 8.0)
			return Vector3(s * 0.31, 1.13 - cos(a) * 1.07, sin(a) * 1.07)), range(9).map(func(i: int) -> float: return 0.034 if i in range(1, 8) else 0.026), dark, 6, 9)
	m.part(2, "post")
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.31, 0.08, 0.25), Vector3(s * 0.38, 0.60, 0.27), 0.032, wood, 7)
		m.tube([Vector3(s * 0.31, 0.08, -0.22), Vector3(s * 0.32, 0.42, -0.25), Vector3(s * 0.31, 0.80, -0.31), Vector3(s * 0.28, 1.12, -0.41)], [0.032, 0.034, 0.030, 0.028], wood, 6, 6)
	m.part(3, "lay")
	m.surf(16, 8, func(u: float, v: float) -> Vector3:  # The seat, a little hollowed.
		var a := u * TAU
		var k := pow(pow(absf(cos(a)), 5.0) + pow(absf(sin(a)), 5.0), -0.2)
		var r: float = [0.0, 0.55, 0.9, 1.0, 1.0, 0.92, 0.5, 0.2, 0.0][roundi(v * 8)]
		return Vector3(cos(a) * k * r * 0.355, [0.415, 0.417, 0.43, 0.42, 0.395, 0.375, 0.37, 0.37, 0.37][roundi(v * 8)], -0.02 + sin(a) * k * r * 0.262), wood, true)
	for s: float in [-1.0, 1.0]:  # The arms.
		m.tube([Vector3(s * 0.345, 0.655, -0.29), Vector3(s * 0.400, 0.625, 0.0), Vector3(s * 0.405, 0.62, 0.30)], [0.030, 0.038, 0.045], dark, 7, 5)
	m.part(4, "lay")
	for i in 5:
		var x := (i - 2) * 0.115
		m.tube([Vector3(x, 0.40, -0.265), Vector3(x, 0.72, -0.315), Vector3(x * 0.95, 1.10, -0.405)], [0.026, 0.034, 0.026], m.vary(HomeKit.PALE_WOOD.lerp(wood, 0.45), 0.03), 5, 4)
	m.tube([Vector3(-0.33, 1.08, -0.40), Vector3(-0.17, 1.14, -0.415), Vector3(0, 1.16, -0.42), Vector3(0.17, 1.14, -0.415), Vector3(0.33, 1.08, -0.40)], [0.045, 0.058, 0.062, 0.058, 0.045], dark, 7, 7)
	m.part(5, "shape")
	_pad(m, Vector3(0, 0.41, -0.015), Vector3(0.30, 0.085, 0.215))


## A plump cushion with soft corners, `half` its size across and deep and all of its height, in the colour a flower can change.
static func _pad(m: MeshKit, at: Vector3, half: Vector3) -> void:
	m.stuff = "cloth"
	m.surf(16, 6, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := pow(pow(absf(cos(a)), 4.0) + pow(absf(sin(a)), 4.0), -0.25)
		var r: float = [0.0, 0.60, 0.92, 1.0, 0.94, 0.5, 0.0][roundi(v * 6)]
		return at + Vector3(cos(a) * k * r * half.x, [1.0, 0.99, 0.82, 0.45, 0.0, 0.0, 0.0][roundi(v * 6)] * half.y, sin(a) * k * r * half.z), HomeKit.CORAL, true)
	m.stuff = ""


## A bent driftwood branch over two feet, with the leaves still on one end.
static func _rope_swing(m: MeshKit) -> void:
	var bark := Color("a58a6a")
	m.part(1, "post")
	m.tube([Vector3(-0.84, 0.0, 0.02), Vector3(-0.88, 0.55, -0.02), Vector3(-0.85, 1.25, 0.02), Vector3(-0.78, 1.84, 0.0), Vector3(-0.57, 2.07, 0.0), Vector3(0.05, 2.13, 0.0), Vector3(0.55, 2.08, 0.0), Vector3(0.94, 2.10, 0.0)],
			[0.145, 0.11, 0.10, 0.10, 0.088, 0.078, 0.070, 0.050], func(u: float, v: float, _p: Vector3) -> Color:
				return bark.lerp(Color("cdb898"), 0.35 + 0.35 * sin(u * TAU * 3.0 + v * 9.0)), 10, 30)
	m.ball(Vector3(-0.84, 0.03, 0.02), Vector3(0.155, 0.08, 0.20), bark, 10, 6, 0.08)
	m.part(2, "post")
	m.tube([Vector3(0.84, 0.0, 0.0), Vector3(0.80, 0.80, 0.02), Vector3(0.83, 1.60, 0.0), Vector3(0.82, 1.92, 0.0)], [0.115, 0.085, 0.080, 0.075], bark.darkened(0.08), 9, 10)
	for s: float in [-1.0, 1.0]:  # The fork the branch rests in.
		m.tube([Vector3(0.82, 1.84, 0.0), Vector3(0.82, 2.00, s * 0.12), Vector3(0.83, 2.23, s * 0.15)], [0.065, 0.052, 0.036], bark.darkened(0.08), 7, 5)
	m.ball(Vector3(0.84, 0.03, 0.0), Vector3(0.155, 0.07, 0.17), HomeKit.STONE, 10, 6, 0.08)
	m.part(3, "rope")
	for x: float in [-0.60, 0.60]:
		m.tube(range(9).map(func(i: int) -> Vector3: return Vector3(x + 0.045 * (i / 8.0 - 0.5) * 2.0, 2.075 + 0.098 * cos(i * TAU / 4.0), 0.098 * sin(i * TAU / 4.0))), range(9).map(func(_i: int) -> float: return 0.024), HomeKit.ROPE, 5, 16)
	m.part(4, "drape")
	m.sway = 0.02
	for i in 11:
		var a := i * 2.4
		var at := Vector3(0.76 + 0.13 * cos(a) - 0.02 * i, 2.17 + 0.05 * sin(i * 1.7), 0.17 * sin(a))
		m.ball(at, Vector3(0.10, 0.045, 0.07), m.vary([HomeKit.LEAF, Color("5f9a4f"), Color("93b25c")][i % 3], 0.04), 7, 5, 0.1)
	m.sway = 0.0


static func _rope_swing__swing(m: MeshKit) -> void:
	m.part(1, "rope")
	for x: float in [-0.60, 0.60]:
		m.stick(Vector3(x, 2.05, 0), Vector3(x, 0.40, 0), 0.021, HomeKit.ROPE, 6)
		for k in 6:  # Loose ends below the knot.
			m.stick(Vector3(x, 0.36, 0), Vector3(x + 0.03 * cos(k * 1.05), 0.27, 0.03 * sin(k * 1.05)), 0.009, HomeKit.ROPE, 4)
		m.ball(Vector3(x, 0.37, 0), Vector3(0.045, 0.036, 0.045), HomeKit.ROPE.darkened(0.06), 8, 5)
	m.part(2, "lay")
	m.surf(20, 9, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := pow(pow(absf(cos(a)), 6.0) + pow(absf(sin(a)), 6.0), -1.0 / 6.0)
		var r: float = [0.0, 0.5, 0.9, 0.98, 1.0, 1.0, 0.98, 0.9, 0.5, 0.0][roundi(v * 9)]
		return Vector3(cos(a) * k * r * 0.68, [0.475, 0.476, 0.476, 0.468, 0.455, 0.425, 0.412, 0.405, 0.405, 0.405][roundi(v * 9)], sin(a) * k * r * 0.17), HomeKit.CORAL, true)


## Two pairs of legs with a beam across, thick rope round every joint.
static func _swing_bench(m: MeshKit) -> void:
	m.part(1, "post")
	m.stuff = "wood"
	for x: float in [-0.94, 0.94]:
		for z: float in [-0.44, 0.44]:
			m.stick(Vector3(x, 0, z), Vector3(x * 0.985, 2.04, z * 0.02), 0.050, HomeKit.WOOD, 9)
		m.stick(Vector3(x, 0.72, -0.285), Vector3(x, 0.72, 0.285), 0.030, HomeKit.DARK_WOOD, 8)
	m.part(2, "lay")
	m.stick(Vector3(-0.99, 1.98, 0), Vector3(0.99, 1.98, 0), 0.058, HomeKit.DARK_WOOD, 10)
	m.part(3, "rope")
	m.stuff = "rope"
	for x: float in [-0.92, -0.80, 0.80, 0.92]:
		for j in 3:
			m.tube(range(9).map(func(k: int) -> Vector3: return Vector3(x + (j - 1) * 0.036, 1.98 + cos(k * TAU / 8.0) * 0.074, sin(k * TAU / 8.0) * 0.074)), range(9).map(func(_k: int) -> float: return 0.019), HomeKit.ROPE, 5, 8)
	m.stuff = ""


static func _swing_bench__swing(m: MeshKit) -> void:
	m.part(1, "rope")
	m.stuff = "rope"
	for x: float in [-0.80, 0.80]:  # Clear of the widest hat, and behind it.
		m.stick(Vector3(x, 1.94, 0), Vector3(x, 1.30, -0.16), 0.023, HomeKit.ROPE, 6)
		m.ball(Vector3(x, 1.29, -0.16), Vector3(0.042, 0.050, 0.042), HomeKit.ROPE.darkened(0.06), 8, 5)
		m.stick(Vector3(x, 1.29, -0.16), Vector3(x, 0.44, 0.19), 0.019, HomeKit.ROPE, 6)
		m.stick(Vector3(x, 1.29, -0.16), Vector3(x, 0.90, -0.205), 0.019, HomeKit.ROPE, 6)
		m.stick(Vector3(x, 0.90, -0.205), Vector3(x, 0.44, -0.17), 0.019, HomeKit.ROPE, 6)
	m.part(2, "lay")
	m.stuff = "boards"
	for i in 3:
		m.box(Vector3(0, 0.445, -0.13 + i * 0.135), Vector3(1.68, 0.040, 0.125), m.vary(Color("d8b27a"), 0.05), Vector3.ZERO, 0.006)
	for i in 2:
		m.box(Vector3(0, 0.70 + i * 0.165, -0.200 - i * 0.012), Vector3(1.68, 0.140, 0.034), HomeKit.CORAL, Vector3(-0.06, 0, 0), 0.006)
	for x: float in [-0.64, 0.64]:
		m.box(Vector3(x, 0.40, 0), Vector3(0.06, 0.05, 0.42), HomeKit.DARK_WOOD, Vector3.ZERO, 0.005)
	m.stuff = ""


static func _bath_tub_bare(m: MeshKit) -> void:
	_bath_tub(m, false)


## An oval tub of staves with brass round it, on four stones that hold their heat, and more foam than it needs.
static func _bath_tub(m: MeshKit, with_towel := true) -> void:
	m.part(1, "set")
	for x: float in [-0.52, 0.52]:
		for z: float in [-0.24, 0.24]:
			m.ball(Vector3(x, 0.055, z), Vector3(0.17, 0.075, 0.14), m.vary(HomeKit.STONE, 0.04), 10, 6, 0.06)
	var rim := func(a: float) -> float: return 0.60 + 0.20 * pow(maxf(0.0, cos(a)), 2.5)  # Higher behind the head.
	var oval := func(a: float, r: float) -> Vector3:
		var k := pow(pow(absf(cos(a)), 2.6) + pow(absf(sin(a)), 2.6), -1.0 / 2.6)
		return Vector3(cos(a) * k * 0.90 * r, 0, sin(a) * k * 0.455 * r)
	m.part(2, "post")
	const STAVES := 22
	m.stuff = "wood"
	var shades := range(STAVES).map(func(i: int) -> Color: return m.vary([Color("b98050"), Color("a86f43"), Color("c58d5c")][i * 7 % 3], 0.03))
	m.surf(STAVES * 2, 7, func(u: float, v: float) -> Vector3:
		var i := roundi(u * STAVES * 2) % (STAVES * 2)
		var a := (i / 2 + (0.01 if i % 2 == 0 else 0.99)) * TAU / STAVES
		var top: float = rim.call(a)
		var row: Array = [[0.0, 0.10], [0.86, 0.10], [0.90, 0.16], [0.965, 0.6 * top], [1.0, top], [0.93, top], [0.90, top - 0.14], [0.0, top - 0.16]][roundi(v * 7)]
		return oval.call(a, row[0]) + Vector3(0, row[1], 0), func(u: float, _v: float, _p: Vector3) -> Color:
			return shades[(roundi(u * STAVES * 2) % (STAVES * 2)) / 2], true)
	m.stuff = ""
	m.part(3, "rope")
	for hoop: Array in [[0.24, 0.925], [0.47, 0.972]]:
		m.tube(range(25).map(func(i: int) -> Vector3: return oval.call(i * TAU / 24.0, hoop[1]) + Vector3(0, hoop[0] + 0.05 * pow(maxf(0.0, cos(i * TAU / 24.0)), 2.5), 0)), range(25).map(func(_i: int) -> float: return 0.022), HomeKit.BRASS, 5, 24)
	m.part(4, "lay")
	m.tube(range(25).map(func(i: int) -> Vector3: return oval.call(i * TAU / 24.0, 0.965) + Vector3(0, rim.call(i * TAU / 24.0), 0)), range(25).map(func(_i: int) -> float: return 0.034), HomeKit.CORAL, 6, 28)
	m.part(5, "shape")
	var foam := Color("ffffff")
	m.glow = -2.85  # It is lit from inside itself, as a face is.
	m.surf(28, 8, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := (1.0 - v) * 0.90
		var y := lerpf(0.56, 0.795, 1.0 - pow(r / 0.90, 2.4)) + 0.016 * sin(a * 5.0 + v * 7.0) * sin(v * PI)
		return oval.call(a, r) + Vector3(0, y, 0), foam, false, true)
	for i in 26:
		var a := i * 2.399
		var r := 0.76 * sqrt((i + 0.6) / 26.0)
		var at: Vector3 = oval.call(a, r)
		if Vector2(at.x - 0.30, at.z).length() < 0.20:  # Where the head comes up.
			continue
		var big: float = [0.115, 0.065, 0.09, 0.05, 0.10][i % 5]
		m.ball(Vector3(at.x, 0.555 + 0.235 * (1.0 - pow(r / 0.90, 2.4)) + big * 0.22, at.z), Vector3(big * 1.2, big, big * 1.15), foam.lerp(Color("cfe6ee"), 0.75 * float(i % 4 == 1)), 7, 5)
	m.glow = 0.0
	if with_towel:
		m.part(6, "drape")  # A towel over the near side.
		_cloth_over(m, -0.46, 0.60, 0.455, 0.125)


## A towel hung over the edge of the bath: down the outside, over the rim and a little way in.
static func _cloth_over(m: MeshKit, x: float, rim: float, z: float, half: float) -> void:
	m.stuff = "cloth"
	var rows := [[0.012, 0.20], [0.012, 0.27], [0.013, 0.275], [0.014, 0.325], [0.015, 0.33], [0.030, 0.52], [0.030, 0.625], [-0.010, 0.655], [-0.055, 0.640], [-0.075, 0.58]]
	var last := rows.size() - 1
	m.surf(8, last, func(u: float, v: float) -> Vector3:
		var row: Array = rows[roundi(v * last)]
		return Vector3(x + (u - 0.5) * 2.0 * half, row[1] + rim - 0.60, z * 0.955 + row[0] + 0.007 * sin(u * 15.0) * (1.0 - v)), func(_u: float, v: float, _p: Vector3) -> Color:
			return HomeKit.CREAM if roundi(v * last) in [2, 3] else HomeKit.CORAL, false, false)
	m.stuff = ""


## A stand like a shepherd's crook, for something to hang from.
static func _hanging_chair(m: MeshKit) -> void:
	var iron := Color("5b5560")
	m.part(1, "set")
	m.tube(range(17).map(func(i: int) -> Vector3: return Vector3(0.43 * cos(i * TAU / 16.0), 0.032, 0.43 * sin(i * TAU / 16.0))), range(17).map(func(_i: int) -> float: return 0.034), iron, 5, 16)
	m.part(2, "post")
	m.tube([Vector3(0, 0.03, -0.44), Vector3(0, 0.70, -0.462), Vector3(0, 1.50, -0.455), Vector3(0, 1.98, -0.33), Vector3(0, 2.10, -0.12), Vector3(0, 2.06, 0.0)], [0.040, 0.036, 0.034, 0.032, 0.030, 0.026], iron, 5, 11)
	m.ball(Vector3(0, 2.045, 0.0), 0.040, HomeKit.BRASS, 8, 6)


## A nest woven of cane, open in front, with a cushion in the bottom of it.
static func _hanging_chair__egg(m: MeshKit) -> void:
	var cane := Color("d8b27a")
	# Half the way round that is left open in front, from the middle: more where a hat brim is.
	var skin := func(u: float, v: float, inner: float) -> Vector3:
		var b := lerpf(0.0, 0.985, v) * PI
		var side := pow(sin(b), 0.52)
		var open := (1.56 + 0.59 * exp(-pow((v - 0.68) / 0.20, 2.0))) * pow(minf(1.0, sin(b) * 1.35), 0.9)
		var a := lerpf(open, TAU - open, u)
		return Vector3(sin(a) * side * (0.465 - inner), 1.12 - cos(b) * (0.83 - inner), cos(a) * side * (0.405 - inner) - 0.01)
	m.part(1, "rope")
	m.stick(Vector3(0, 2.03, 0), Vector3(0, 1.88, -0.01), 0.018, HomeKit.BRASS, 6)
	m.part(2, "shape")
	const AROUND := 14
	const UP := 9
	for inside in 2:
		m.surf(AROUND, UP, func(u: float, v: float) -> Vector3: return skin.call(u, v, inside * 0.016), func(u: float, _v: float, _p: Vector3) -> Color:
			return cane.darkened(0.42 if roundi(u * AROUND) % 2 else 0.20), false, true)
	for i in 8:  # The canes that go round, thick enough to show inside and out.
		var v := lerpf(0.13, 0.87, i / 7.0)
		m.tube(range(9).map(func(k: int) -> Vector3: return skin.call(k / 8.0, v, 0.008)), range(9).map(func(_k: int) -> float: return 0.031), m.vary(cane, 0.04), 4, 8)
	m.part(3, "lay")
	var edge := range(23).map(func(i: int) -> Vector3:
		var t := i / 22.0 * 2.0
		return skin.call(0.0, t if t <= 1.0 else 2.0 - t, 0.012) if t <= 1.0 else skin.call(1.0, 2.0 - t, 0.012))
	m.tube(edge, edge.map(func(_p: Vector3) -> float: return 0.030), Color("b98a54"), 5, 24)
	m.part(4, "shape")
	_pad(m, Vector3(0, 0.35, 0.02), Vector3(0.33, 0.11, 0.25))


## The arbour is older than this file and is drawn in BuildModels. Its board hangs from here so that it can swing.
static func _arbour(m: MeshKit) -> void:
	BuildModels._arbour(m)


static func _arbour__swing(m: MeshKit) -> void:
	BuildModels.arbour_swing(m)
