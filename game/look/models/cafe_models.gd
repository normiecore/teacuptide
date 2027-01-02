class_name CafeModels
extends RefCounted
## The penguins' cafe at River Mouth. Outside: a small house on the right bank, with a striped awning and a penguin on the
## sign. Inside, in a space of its own: y is up from the floor and +z is towards the view. The long window on the left looks
## over the landing. The counter is at the back, and whoever serves stands on a plank behind it.

const Kit := preload("res://look/models/home/kitchen.gd")
const W := 2.05  ## From the middle to a side wall.
const D := 3.2  ## And to the back and the front.
const H := 2.75
const TABLE := Vector3(-0.92, 0, 0.55)  ## The one by the window, for the player and friends.
const SILL := 1.90  ## From the middle to the sill, which comes farther in than the wall. A chair's back stays clear of it.
const TOP := 0.690  ## How high a table is.
const FAR := Vector3(0.94, 0, 0.0)  ## The one where others sit.
## Round the table by the window: where each chair stands and which way it faces. Across first, then the ends.
const CHAIRS := [[Vector3(0.60, 0, 0.0), -PI * 0.5], [Vector3(-0.58, 0, 0.0), PI * 0.5], [Vector3(0.0, 0, 0.62), PI], [Vector3(0.0, 0, -0.62), 0.0]]
const OTHERS := [[Vector3(-0.10, 0, -0.64), -0.1], [Vector3(0.54, 0, 0.16), -PI * 0.5 - 0.35]]
const BOX := Vector3(-1.95, 0.835, -0.45)  ## The games, on the sill of the window beside that table.
const BOX_YAW := 1.45
const ON_CHAIR := 0.50
const ASIDE := Vector3(-0.275, 0, -0.335)  ## Where a cup stands while a game is on, for somebody who faces +z, from the middle of the table.
const ENTRY := Vector2i(0, 4)
const COUNTER := Vector3(0.10, 0.66, -2.42)  ## Whoever runs the place, on the plank.
const WAITS := Vector3(-0.95, 0, -1.25)  ## And whoever carries the cups, until there is one.
const SERVES := Vector3(-0.20, 0, -0.35)  ## Beside the table.
const STANDS := Vector3(-0.15, 0, -1.25)  ## Where a friend waits who has not sat down.
const SLATE := Vector3(-0.90, 1.80, -3.12)

## The house outside, as the beach counts.
const HOUSE := Vector3(7.05, 0.25, 2.56)
const DOOR := Vector3(7.47, 0.25, 1.58)
const BY_DOOR := Vector2i(14, 8)
const BLOCKS := [Vector2i(13, 10), Vector2i(14, 9), Vector2i(15, 9), Vector2i(14, 10), Vector2i(15, 10), Vector2i(14, 11), Vector2i(15, 11)]


static func at(t: Vector2i) -> Vector3:
	return Vector3(t.x * 0.6, 0, t.y * 0.6)


## Between the tables, and from the door to the counter.
## They stand at the door and look in, then sit down. Nobody walks about among the tables.
static func can_walk(t: Vector2i) -> bool:
	return t == ENTRY


static func chair(i: int) -> Vector3:
	return TABLE + (CHAIRS[i][0] as Vector3)


static func room(m: MeshKit) -> void:
	m.keep_shape = true
	var cream := Color("f3e6cb")
	var teal := Color("3f8a8c")
	m.stuff = "clay"
	for i in 12:  # A glazed floor, cream and slate, as a penguin is.
		for j in 16:
			var s := 2.0 * W / 12.0
			var c := Color("f1e5cc") if (i + j) % 2 else Color("4c6478")
			m.box(Vector3(-W + (i + 0.5) * s, -0.04, D - (j + 0.5) * s), Vector3(s - 0.012, 0.08, s - 0.012), m.vary(c, 0.035), Vector3.ZERO, 0.0)
	m.box(Vector3(0, -0.07, 0), Vector3(2 * W, 0.08, 2 * D), Color("b9a78b"), Vector3.ZERO, 0.0)
	m.stuff = "wood"
	# The back wall, whole. The left one has the long window, and the right one a small round one.
	m.box(Vector3(0, H * 0.5 + 0.2, -D - 0.06), Vector3(2 * W + 0.2, H + 0.4, 0.1), cream, Vector3.ZERO, 0.0)
	m.box(Vector3(W + 0.06, H * 0.5, 0), Vector3(0.1, H, 2 * D), cream, Vector3.ZERO, 0.0)
	m.box(Vector3(-W - 0.06, 0.38, 0), Vector3(0.1, 0.76, 2 * D), cream, Vector3.ZERO, 0.0)
	m.box(Vector3(-W - 0.06, 2.42, 0), Vector3(0.1, 0.66, 2 * D), cream, Vector3.ZERO, 0.0)
	m.box(Vector3(-W - 0.06, 1.4, -2.85), Vector3(0.1, 1.5, 0.75), cream, Vector3.ZERO, 0.0)
	m.box(Vector3(-W - 0.06, 1.4, 2.75), Vector3(0.1, 1.5, 0.95), cream, Vector3.ZERO, 0.0)
	# Boards up to the sill.
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(side * (W - 0.004), 0.37, 0), Vector3(0.02, 0.74, 2 * D), teal.darkened(0.45), Vector3.ZERO, 0.0)
	m.box(Vector3(0, 0.37, -D + 0.004), Vector3(2 * W, 0.74, 0.02), teal.darkened(0.45), Vector3.ZERO, 0.0)
	for side: float in [-1.0, 1.0]:
		for i in 20:
			var z := -D + (i + 0.5) * 2 * D / 20.0
			m.box(Vector3(side * (W - 0.02), 0.37, z), Vector3(0.05, 0.74, 2 * D / 20.0 - 0.018), m.vary(teal, 0.04), Vector3.ZERO, 0.006)
		m.box(Vector3(side * (W - 0.04), 0.76, 0), Vector3(0.12, 0.05, 2 * D), HomeKit.PALE_WOOD, Vector3.ZERO, 0.01)
	for i in 15:
		m.box(Vector3(-W + (i + 0.5) * 2 * W / 15.0, 0.37, -D + 0.02), Vector3(2 * W / 15.0 - 0.018, 0.74, 0.05), m.vary(teal, 0.04), Vector3.ZERO, 0.006)
	# The roof: boards, and beams under them.
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * (W + 0.1), H - 0.02, 0)
		var b := Vector3(0, H + 0.75, 0)
		for i in 7:
			var p := a.lerp(b, (i + 0.5) / 7.0)
			m.box(p, Vector3(a.distance_to(b) / 7.0 + 0.02, 0.06, 2 * D + 0.2), m.vary(Color("d9c6a2"), 0.04), Vector3(0, 0, -s * atan2(0.77, W + 0.1)), 0.006)
	m.box(Vector3(0, H + 0.45, -D - 0.06), Vector3(2.6, 0.8, 0.1), cream, Vector3.ZERO, 0.0)
	for z: float in [-2.2, -0.5, 1.2]:
		m.box(Vector3(0, H - 0.06, z), Vector3(2 * W, 0.13, 0.13), HomeKit.WOOD, Vector3.ZERO, 0.014)
	# The long window: a deep sill and thin bars.
	m.box(Vector3(-W + 0.02, 0.80, -0.1), Vector3(0.26, 0.05, 4.75), HomeKit.PALE_WOOD, Vector3.ZERO, 0.012)
	for z: float in [-2.46, -1.28, -0.10, 1.08, 2.26]:
		m.box(Vector3(-W - 0.02, 1.43, z), Vector3(0.09, 1.3, 0.07), Color("fbf3de"), Vector3.ZERO, 0.008)
	m.box(Vector3(-W - 0.02, 2.08, -0.1), Vector3(0.11, 0.08, 4.8), Color("fbf3de"), Vector3.ZERO, 0.008)


static func outside(o: MeshKit) -> void:
	var far := Color("8fd0cf")
	o.surf(24, 14, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-3.4, -58.5, v * v), -0.75, lerpf(-170.0, 170.0, u)), func(_u: float, v: float, _p: Vector3) -> Color: return Color("3aa19f").lerp(far, v), false, false)
	o.stuff = "leaf"
	for i in 40:  # The other bank.
		var z := -62.0 + i * 3.1
		o.ball(Vector3(-40.0 - 3.0 * sin(i * 1.7), -0.4, z), Vector3(2.4, 1.6 + 1.1 * sin(i * 0.9) + 0.7 * sin(i * 2.3), 2.5), Color("6fa070").lerp(Color("93b98a"), 0.5 + 0.5 * sin(i * 2.1)), 10, 7, 0.1)
	o.stuff = "wood"
	var tar := Color("8b7360")
	for i in 22:  # The landing stage, right outside.
		o.box(Vector3(-3.9 - 0.27 * i, -0.28, 0.2), Vector3(0.25, 0.06, 1.7), o.vary(tar.lightened(0.25), 0.06), Vector3(0, 0.02 * (i % 3), 0), 0.010)
	for i in 5:
		for s: float in [-1.0, 1.0]:
			o.tube([Vector3(-4.0 - 1.4 * i, -1.5, 0.2 + s * 0.95), Vector3(-4.0 - 1.4 * i, 0.42, 0.2 + s * 0.95)], [0.10, 0.08], tar, 8, 2)
	o.stick(Vector3(-3.9, 0.36, -0.75), Vector3(-9.7, 0.36, -0.75), 0.035, tar.lightened(0.15), 6)
	o.stick(Vector3(-3.9, 0.36, 1.15), Vector3(-9.7, 0.36, 1.15), 0.035, tar.lightened(0.15), 6)


static func counter(m: MeshKit) -> void:
	var z := -1.95
	m.stuff = "clay"
	for i in 14:  # Glazed tiles in three rows, and a clay foot.
		for j in 3:
			var c: Color = [Color("2f6f86"), Color("3c8796"), Color("2f6f86")][j]
			if (i + j) % 5 == 2: c = HomeKit.CREAM
			m.box(Vector3(-1.2 + i * 0.231, 0.19 + j * 0.22, z + 0.28), Vector3(0.222, 0.207, 0.05), m.vary(c, 0.05), Vector3.ZERO, 0.006)
	m.box(Vector3(0.305, 0.04, z), Vector3(3.24, 0.09, 0.62), HomeKit.CLAY, Vector3.ZERO, 0.012)
	m.box(Vector3(0.305, 0.38, z - 0.02), Vector3(3.2, 0.66, 0.52), HomeKit.CREAM, Vector3.ZERO, 0.01)
	m.stuff = "wood"
	Kit.slab(m, Vector3(0.305, 0.755, z), Vector3(3.36, 0.07, 0.74), Kit.grain(m, Color("c99b63")), 10.0, Vector3.ZERO, 28)
	# A plank to stand on behind it, because whoever runs the place is short.
	m.box(Vector3(0.3, 0.33, z - 0.56), Vector3(3.0, 0.66, 0.42), HomeKit.WOOD, Vector3.ZERO, 0.012)
	# The urn.
	var u := Vector3(1.28, 0.79, z - 0.02)
	m.stuff = "brass"
	HomeKit.turned(m, u, [[0.0, 0.0], [0.0, 0.17], [0.04, 0.16], [0.07, 0.12], [0.11, 0.17], [0.32, 0.20], [0.48, 0.18], [0.54, 0.11], [0.58, 0.12], [0.61, 0.05], [0.66, 0.035], [0.69, 0.0]], HomeKit.BRASS, 22)
	m.tube([u + Vector3(0, 0.17, 0.18), u + Vector3(0, 0.17, 0.27), u + Vector3(0, 0.12, 0.29)], [0.022, 0.020, 0.016], HomeKit.BRASS.darkened(0.1), 7, 5)
	for s: float in [-1.0, 1.0]:
		m.tube([u + Vector3(s * 0.19, 0.25, 0), u + Vector3(s * 0.27, 0.32, 0), u + Vector3(s * 0.18, 0.40, 0)], [0.016, 0.018, 0.016], HomeKit.DARK_WOOD, 6, 7)
	# Buns under a glass, and a plate of something flat.
	m.stuff = "clay"
	for p: Array in [[Vector3(-0.80, 0.79, z + 0.03), "a"], [Vector3(-0.34, 0.79, z + 0.05), "b"]]:
		HomeKit.turned(m, p[0], [[0.0, 0.0], [0.0, 0.09], [0.05, 0.05], [0.09, 0.06], [0.10, 0.20], [0.125, 0.21], [0.115, 0.17], [0.11, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color: return HomeKit.CREAM if v > 0.45 else HomeKit.CORAL, 24)
	for i in 6:
		var a := i * TAU / 5.0
		var r := 0.0 if i == 5 else 0.115
		var up := 0.175 if i == 5 else 0.0
		m.ball(Vector3(-0.80 + cos(a) * r, 0.94 + up * 0.5, z + 0.03 + sin(a) * r), Vector3(0.068, 0.050, 0.068), Color("c98442"), 12, 7, 0.03)
		m.ball(Vector3(-0.80 + cos(a) * r, 0.972 + up * 0.5, z + 0.03 + sin(a) * r), Vector3(0.040, 0.022, 0.040), Color("fbf1dc"), 9, 5)
	for i in 5:
		var a := i * TAU / 5.0
		m.ball(Vector3(-0.34 + cos(a) * 0.09, 0.925 + 0.012 * (i % 2), z + 0.05 + sin(a) * 0.09), Vector3(0.062, 0.017, 0.045), Color("e0b064"), 10, 5, 0.03)
	for i in 3:  # Cups waiting.
		cup_at(m, Vector3(0.52 + 0.17 * i, 0.79, z + 0.06 + 0.03 * (i % 2)), [HomeKit.CORAL, HomeKit.SEA, HomeKit.GOLD][i])
	m.stuff = ""


static func saucer(m: MeshKit, s := 1.0, p := Vector3.ZERO) -> void:
	HomeKit.turned(m, p, [[0.0, 0.0], [0.0, 0.088 * s], [0.008 * s, 0.100 * s], [0.014 * s, 0.096 * s], [0.010 * s, 0.0]], HomeKit.CREAM, 20)


## Alone with what is in it, or on its saucer and empty.
static func cup_at(m: MeshKit, p: Vector3, c: Color, full: Variant = null, s := 1.0) -> void:
	if not full is Color:
		saucer(m, s, p)
	var q := p + Vector3(0, 0.012 * s, 0)
	HomeKit.turned(m, q, [[0.0, 0.0], [0.0, 0.034 * s], [0.018 * s, 0.047 * s], [0.055 * s, 0.060 * s], [0.088 * s, 0.063 * s], [0.090 * s, 0.056 * s], [0.070 * s, 0.054 * s], [0.070 * s, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
		return HomeKit.CREAM.darkened(0.12) if v > 0.86 else HomeKit.CREAM if v > 0.60 else c, 22)
	m.tube([q + Vector3(0.056, 0.070, 0) * s, q + Vector3(0.094, 0.066, 0) * s, q + Vector3(0.090, 0.030, 0) * s, q + Vector3(0.050, 0.024, 0) * s], [0.008 * s, 0.009 * s, 0.009 * s, 0.008 * s], c, 7, 8)
	if full is Color:
		HomeKit.turned(m, q + Vector3(0, 0.073 * s, 0), [[0.0, 0.0545 * s], [0.0012 * s, 0.050 * s], [0.0012 * s, 0.0]], (full as Color), 20)


static func shelves(m: MeshKit) -> void:
	var z := -D + 0.05
	for row in 2:
		var y := 1.38 + row * 0.44
		m.stuff = "wood"
		Kit.slab(m, Vector3(0.98, y, z + 0.13), Vector3(1.96, 0.045, 0.27), Kit.grain(m, HomeKit.WOOD), 10.0, Vector3.ZERO, 16)
		for x: float in [0.25, 1.75]:
			m.stick(Vector3(x, y - 0.17, z + 0.01), Vector3(x, y - 0.02, z + 0.20), 0.018, HomeKit.DARK_WOOD, 6)
		m.stuff = "clay"
		var paints := [HomeKit.CORAL, HomeKit.SEA, HomeKit.GOLD, HomeKit.LEAF, HomeKit.PLUM, HomeKit.CREAM]
		for i in 8:
			var at_ := Vector3(0.16 + i * 0.236, y + 0.022, z + 0.13)
			var c: Color = paints[(i * 5 + row * 2) % 6]
			if (i + row * 3) % 4 == 1:  # A jar with a lid.
				HomeKit.turned(m, at_, [[0.0, 0.0], [0.0, 0.065], [0.03, 0.085], [0.15, 0.088], [0.18, 0.070], [0.185, 0.078], [0.205, 0.070], [0.215, 0.018], [0.240, 0.022], [0.245, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color: return HomeKit.CREAM if v > 0.5 else c, 18)
			else:
				cup_at(m, at_, c, null, 1.15)
	# The menu: a slate with things drawn on it.
	var at_ := Vector3(-0.90, 1.80, z + 0.03)
	m.stuff = "wood"
	Kit.slab(m, at_, Vector3(1.22, 0.05, 1.02), HomeKit.WOOD, 9.0, Vector3(PI * 0.5, 0, 0), 20)
	m.stuff = "clay"
	Kit.slab(m, at_ + Vector3(0, 0, 0.022), Vector3(1.10, 0.03, 0.90), Color("35444c"), 9.0, Vector3(PI * 0.5, 0, 0), 20)
	var chalk := Color("f4ead2")
	m.keep_shape = true
	for i in 4:
		var p := at_ + Vector3(-0.34, 0.27 - i * 0.185, 0.045)
		var c: Color = [Color("f0a58e"), Color("9fd0c9"), Color("f3cf7c"), Color("bcd68f")][i]
		m.tube([p + Vector3(-0.07, 0.045, 0), p + Vector3(-0.055, -0.03, 0), p + Vector3(0.0, -0.05, 0), p + Vector3(0.055, -0.03, 0), p + Vector3(0.07, 0.045, 0), p + Vector3(-0.07, 0.045, 0)], [0.007, 0.007, 0.007, 0.007, 0.007, 0.007], c, 4, 20)
		m.tube([p + Vector3(0.06, 0.03, 0), p + Vector3(0.105, 0.02, 0), p + Vector3(0.05, -0.02, 0)], [0.006, 0.006, 0.006], c, 4, 8)
		var line := []
		for k in 15:
			line.append(p + Vector3(0.19 + k * 0.035, 0.012 * sin(k * 2.3 + i) + 0.008 * sin(k * 5.1), 0))
		m.tube(line, line.map(func(_q: Vector3) -> float: return 0.0065), chalk, 4, 40)
	m.keep_shape = false
	m.stuff = ""


static func hung(m: MeshKit) -> void:
	for p: Vector3 in [Vector3(-1.12, 2.06, 0.55), Vector3(1.16, 2.06, 0.0), Vector3(0.45, 2.12, -1.95)]:
		m.stuff = "rope"
		m.stick(p + Vector3(0, 0.20, 0), Vector3(p.x, H - 0.02, p.z), 0.009, HomeKit.DARK_WOOD, 5)
		m.stuff = "clay"
		HomeKit.turned(m, p, [[0.20, 0.0], [0.20, 0.035], [0.17, 0.05], [0.11, 0.12], [0.02, 0.20], [0.0, 0.21], [0.008, 0.195], [0.10, 0.11], [0.15, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color: return Color("fff0cf") if v > 0.70 else HomeKit.CREAM if v > 0.56 else HomeKit.CORAL, 24)
		m.glow = 0.9
		m.ball(p + Vector3(0, 0.035, 0), 0.05, Color("ffe2a0"), 10, 7)
		m.glow = 0.0
	m.stuff = "cloth"  # A mat inside the door.
	HomeKit.turned(m, Vector3(0.15, 0, 2.15), [[0.002, 0.0], [0.002, 0.74], [0.018, 0.74], [0.026, 0.70], [0.026, 0.56], [0.026, 0.42], [0.026, 0.28], [0.026, 0.14], [0.026, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color: return HomeKit.CREAM if roundi(v * 8.0) % 2 else HomeKit.CORAL, 40)
	# Ferry things on the right: a life ring with a red and cream band, and a row of pegs.
	m.stuff = "cloth"
	var ring := []
	for i in 25:
		ring.append(Vector3(W - 0.09, 1.55 + sin(i * TAU / 24.0) * 0.27, -0.80 + cos(i * TAU / 24.0) * 0.27))
	m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.075), func(_u: float, v: float, _p: Vector3) -> Color:
		return HomeKit.CORAL if fposmod(v * 4.0, 1.0) < 0.32 else Color("fbf3de"), 10, 48)
	m.stuff = ""


static func flowers(m: MeshKit) -> void:
	m.stuff = "clay"
	HomeKit.turned(m, Vector3(0, TOP, -0.02), [[0.0, 0.0], [0.0, 0.035], [0.04, 0.046], [0.08, 0.026], [0.105, 0.032], [0.10, 0.0]], HomeKit.SEA, 14)
	for i in 3:
		Kit.stem(m, ["boronia", "white_boronia", "tea_tree"][i], Vector3(0, TOP + 0.08, -0.02), Vector3(sin(i * 2.1) * 0.35, 1, cos(i * 2.1) * 0.35), 0.11 + 0.02 * i, false, 0.7)
	m.stuff = ""


static func tray(m: MeshKit) -> void:
	m.stuff = "wood"
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.17], [0.012, 0.19], [0.03, 0.195], [0.028, 0.18], [0.014, 0.17], [0.014, 0.0]], HomeKit.PALE_WOOD, 24)
	m.stuff = ""


# --- Outside ------------------------------------------------------------------------------------------------------------


## It is drawn with the trees of the beach, so it costs no draw of its own. The door is in the side that looks back at the
## land, where everybody comes from, under the awning.
static func house(m: MeshKit) -> void:
	var before := m.xf
	m.xf = before * Transform3D(Basis(Vector3.UP, PI), HOUSE)  # +z is now out of the front, towards the land.
	var w := 1.0  # Half its width and half its depth.
	var d := 0.95
	var h := 1.70
	var teal := Color("3f8a8c")
	var wall := Color("f3e6cb")
	m.stuff = "clay"
	m.box(Vector3(0, -0.2, 0), Vector3(w * 2 + 0.16, 0.5, d * 2 + 0.16), Color("b8b2a6"), Vector3.ZERO, 0.0)
	m.stuff = "wood"
	for i in 9:
		var x := -w + (i + 0.5) * 2.0 * w / 9.0
		for z: float in [-d, d]:
			m.box(Vector3(x, 0.32, z), Vector3(2.0 * w / 9.0 - 0.014, 0.60, 0.07), m.vary(teal, 0.04), Vector3.ZERO, 0.0)
	for i in 8:
		var z := -d + (i + 0.5) * 2.0 * d / 8.0
		for x: float in [-w, w]:
			m.box(Vector3(x, 0.32, z), Vector3(0.07, 0.60, 2.0 * d / 8.0 - 0.014), m.vary(teal, 0.04), Vector3.ZERO, 0.0)
	m.box(Vector3(0, 1.16, 0), Vector3(w * 2, 1.08, d * 2), wall, Vector3.ZERO, 0.0)
	m.box(Vector3(0, 0.64, 0), Vector3(w * 2 + 0.13, 0.06, d * 2 + 0.13), HomeKit.PALE_WOOD, Vector3.ZERO, 0.0)
	for z: float in [-d + 0.01, d - 0.01]:  # The gables.
		m.quad(Vector3(-w, h, z), Vector3(w, h, z), Vector3(0.01, h + 0.72, z), Vector3(-0.01, h + 0.72, z), wall, Vector3(0, h, 0))
	var lean := atan2(0.80, w + 0.24)
	for s: float in [-1.0, 1.0]:
		for row in 5:
			var k := (row + 0.5) / 5.0
			for i in 6:
				var z := ((i + 0.5 + 0.5 * float(row % 2)) / 6.0 - 0.5) * (d * 2 + 0.34)
				if absf(z) > d + 0.17:
					continue
				m.box(Vector3(s * k * (w + 0.24), h + 0.78 - k * 0.80, z), Vector3(0.33, 0.05, 0.37), m.vary(Color("55707c"), 0.05), Vector3(0, 0, -s * lean * 0.9), 0.0)
	m.tube([Vector3(0, h + 0.82, -d - 0.2), Vector3(0, h + 0.82, d + 0.2)], [0.07, 0.07], Color("3d5260"), 6, 1)
	m.stuff = "clay"
	m.tube([Vector3(0.52, h + 0.2, -0.45), Vector3(0.52, h + 1.0, -0.45)], [0.13, 0.12], HomeKit.CLAY, 8, 1)
	m.stuff = "wood"
	# The door, in two halves, and the window beside it with a light behind.
	m.box(Vector3(-0.42, 0.66, d + 0.03), Vector3(0.68, 1.30, 0.07), Color("fbf3de"), Vector3.ZERO, 0.0)
	m.box(Vector3(-0.42, 0.36, d + 0.06), Vector3(0.56, 0.62, 0.06), HomeKit.CORAL, Vector3.ZERO, 0.006)
	m.box(Vector3(-0.42, 0.98, d + 0.06), Vector3(0.56, 0.56, 0.06), HomeKit.CORAL, Vector3.ZERO, 0.006)
	m.box(Vector3(0.42, 1.04, d + 0.03), Vector3(0.80, 0.62, 0.07), Color("fbf3de"), Vector3.ZERO, 0.0)
	m.glow = 0.55
	m.box(Vector3(-0.42, 1.02, d + 0.095), Vector3(0.34, 0.34, 0.02), Color("ffd98a"), Vector3.ZERO, 0.0)
	m.box(Vector3(0.42, 1.04, d + 0.07), Vector3(0.68, 0.50, 0.02), Color("ffd98a"), Vector3.ZERO, 0.0)
	m.glow = 0.0
	m.stick(Vector3(0.42, 0.80, d + 0.09), Vector3(0.42, 1.28, d + 0.09), 0.016, Color("fbf3de"), 4)
	m.box(Vector3(0.42, 0.68, d + 0.13), Vector3(0.90, 0.05, 0.22), HomeKit.PALE_WOOD, Vector3.ZERO, 0.0)
	m.stuff = "brass"
	m.ball(Vector3(-0.20, 0.62, d + 0.11), 0.035, HomeKit.BRASS, 7, 5)
	# The awning, in stripes, with a scalloped edge.
	m.stuff = "cloth"
	for i in 10:
		var x := -w - 0.02 + (i + 0.5) * (2.0 * w + 0.04) / 10.0
		var c: Color = HomeKit.CORAL if i % 2 == 0 else Color("fbf3de")
		var wide := (2.0 * w + 0.04) / 10.0
		m.box(Vector3(x, 1.50, d + 0.27), Vector3(wide, 0.03, 0.62), c, Vector3(0.42, 0, 0), 0.0)
		m.ball(Vector3(x, 1.36, d + 0.55), Vector3(wide * 0.5, 0.09, 0.02), c, 7, 4)
	# The sign on its post, where the path comes by: a penguin with a cup.
	m.stuff = "wood"
	var p := Vector3(1.37, 0, 0.06)
	m.stick(p + Vector3(0, -0.1, 0), p + Vector3(0, 1.10, 0), 0.045, HomeKit.DARK_WOOD, 6)
	m.box(p + Vector3(0, 1.26, 0), Vector3(0.58, 0.58, 0.06), HomeKit.PALE_WOOD, Vector3.ZERO, 0.008)
	m.stuff = "clay"
	var q := p + Vector3(0, 1.24, 0.045)
	m.ball(q, Vector3(0.14, 0.20, 0.022), Color("3d5f7a"), 14, 6)
	m.ball(q + Vector3(0, -0.03, 0.012), Vector3(0.090, 0.145, 0.018), Color("fbf3de"), 12, 6)
	m.ball(q + Vector3(0, 0.125, 0.012), Vector3(0.05, 0.022, 0.02), HomeKit.GOLD, 8, 4)
	for s: float in [-1.0, 1.0]:
		m.ball(q + Vector3(s * 0.045, 0.155, 0.018), 0.015, Color("fbf3de"), 6, 4)
	m.ball(q + Vector3(0.13, -0.02, 0.03), Vector3(0.05, 0.04, 0.02), HomeKit.CORAL, 8, 4)
	m.stuff = ""
	m.xf = before


## The wall with the door in it. It is there only for somebody at a table: from the door the room is seen without it.
static func front(m: MeshKit) -> void:
	m.keep_shape = true
	m.stuff = "wood"
	var cream := Color("f3e6cb")
	var teal := Color("3f8a8c")
	m.box(Vector3(0, H * 0.5 + 0.2, D + 0.06), Vector3(2 * W + 0.2, H + 0.4, 0.1), cream, Vector3.ZERO, 0.0)
	m.box(Vector3(0, H + 0.45, D + 0.06), Vector3(2.6, 0.8, 0.1), cream, Vector3.ZERO, 0.0)
	m.box(Vector3(0, 0.37, D - 0.004), Vector3(2 * W, 0.74, 0.02), teal.darkened(0.45), Vector3.ZERO, 0.0)
	for i in 15:
		m.box(Vector3(-W + (i + 0.5) * 2 * W / 15.0, 0.37, D - 0.02), Vector3(2 * W / 15.0 - 0.018, 0.74, 0.05), m.vary(teal, 0.04), Vector3.ZERO, 0.0)
	m.box(Vector3(0.15, 1.0, D - 0.04), Vector3(1.10, 2.06, 0.08), Color("fbf3de"), Vector3.ZERO, 0.0)
	m.box(Vector3(0.15, 0.50, D - 0.07), Vector3(0.94, 0.94, 0.08), HomeKit.CORAL, Vector3.ZERO, 0.008)
	m.box(Vector3(0.15, 1.48, D - 0.07), Vector3(0.94, 0.94, 0.08), HomeKit.CORAL, Vector3.ZERO, 0.008)
	m.stuff = ""
	m.glow = 0.8
	m.box(Vector3(0.15, 1.52, D - 0.115), Vector3(0.62, 0.62, 0.02), Color("cfe9e6"), Vector3.ZERO, 0.0)
	m.box(Vector3(-1.25, 1.52, D + 0.0), Vector3(0.86, 0.80, 0.04), Color("cfe9e6"), Vector3.ZERO, 0.0)
	m.glow = 0.0
	m.stuff = "wood"
	for x: float in [-1.70, -1.25, -0.80]:
		m.box(Vector3(x, 1.52, D - 0.03), Vector3(0.06, 0.86, 0.06), Color("fbf3de"), Vector3.ZERO, 0.0)
	m.box(Vector3(-1.25, 1.08, D - 0.06), Vector3(1.06, 0.05, 0.16), HomeKit.PALE_WOOD, Vector3.ZERO, 0.0)
	m.stuff = "brass"
	m.ball(Vector3(0.52, 0.98, D - 0.14), 0.045, HomeKit.BRASS, 8, 6)
	m.stuff = ""
	m.keep_shape = false
