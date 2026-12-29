class_name LodgingModels
extends RefCounted
## The giant crab's old shell, once somebody lives in it. Inside: one wide room that goes up in a coil, the round mouth with
## the beach beyond it, the hollow where the crab sat, roots of what the player planted on top, and what whoever moved in has
## brought. In its own space: y is up from the floor, +z is towards the view. Outside: a floor of planks in the mouth, and a
## way to it over the posts of the old jetty.

const HALF := 3.5
const DEEP := 2.9
const HIGH := 8.6
const MOUTH := Vector3(0.95, 1.52, -2.9)
const R := 1.46
const ENTRY := Vector2i(1, -3)
const HOLLOW := Vector3(-0.15, 0.0, 0.75)
const TABLE := Vector3(-1.72, 0.0, -1.45)
const ROOTS := Vector3(-0.25, 5.0, -2.0)
const KETTLE := Vector3(1.95, 0.0, 0.55)
const LAMP := Vector3(-1.45, 2.05, -1.35)  ## Hangs over the table.
const STANDS := {"mapmaker": [Vector3(-0.85, 0, -1.15), -0.25], "holiday": [Vector3(1.62, 0, -0.70), -0.45]}  ## Where each is, and which way they face.
const BESIDE := {"mapmaker": Vector2i(0, -1), "holiday": Vector2i(1, 0)}  ## Where to stand to talk to them.
const WOOD := Color("a97a4a")
const TARRED := Color("7a6552")

## The way out to it, as the beach counts: from the last of the sand, between the old posts, to the mouth.
const WAY := [Vector3(21.35, 0.30, 2.95), Vector3(22.75, 0.44, 5.25), Vector3(25.35, 0.50, 8.75), Vector3(27.95, 0.52, 12.25)]
const LIES := Vector3(31.5, 0, 151.5)  ## The old shell, in the world, and the way it is turned: with its mouth to the beach.
const YAW := -2.3
const FROM := Vector2i(29, 11)  ## The square on the sand where that begins.


static func at(t: Vector2i) -> Vector3:
	return Vector3(t.x * 0.75, 0, t.y * 0.75)


static func can_walk(t: Vector2i) -> bool:
	if t == ENTRY:
		return true
	return absi(t.x) <= 3 and t.y >= -2 and t.y <= 2 and t not in [Vector2i(-3, -2), Vector2i(-2, -2), Vector2i(-1, -2), Vector2i(-3, -1), Vector2i(-2, -1), Vector2i(-1, -1), Vector2i(3, -2), Vector2i(2, -2), Vector2i(3, -1), Vector2i(2, -1)]


static func room() -> ArrayMesh:
	return OldHouseModels.room(HALF, DEEP, HIGH, MOUTH, R + 0.06)


## What was there before anybody came.
static func things(m: MeshKit) -> void:
	# The lip of the shell, thick and worn.
	m.stuff = "spiral_shell"
	m.keep_shape = true
	var path := []
	var radii := []
	for i in 35:  # A little more than once round, so that no seam shows.
		var a := i * TAU / 32.0 - PI * 0.5
		path.append(MOUTH + Vector3(cos(a), sin(a), 0) * (R + 0.15) + Vector3(0, 0, 0.05))
		radii.append(0.27 + 0.04 * sin(a * 3.0 + 1.0))
	m.tube(path, radii, func(u: float, v: float, _p: Vector3) -> Color: return Color("f0dccb").lerp(Color("d98f73"), 0.5 + 0.5 * sin(u * TAU + v * 9.0)), 10, 52)
	m.stuff = "smooth"
	# Where the crab sat: a hollow, polished by going round in it, with the ring that its legs made.
	m.surf(40, 8, func(u: float, v: float) -> Vector3:
		var r: float = [0.0, 0.42, 0.74, 0.98, 1.12, 1.22, 1.34, 1.46, 1.52][roundi(v * 8.0)]
		var y: float = [0.012, 0.014, 0.022, 0.045, 0.075, 0.095, 0.075, 0.030, 0.0][roundi(v * 8.0)]
		var a := u * TAU
		return HOLLOW + Vector3(cos(a) * r * 1.12, y * (1.0 + 0.25 * sin(a * 4.0)), sin(a) * r * 0.80), func(u: float, v: float, _p: Vector3) -> Color:
			return Color("f3e4d4").lerp(Color("d9bfa5"), smoothstep(0.30, 0.62, v)).lerp(Color("c4a88a"), smoothstep(0.62, 1.0, v)).darkened(0.10 * smoothstep(0.86, 1.0, sin(u * TAU * 8.0 + v * 3.0)) * smoothstep(0.3, 0.6, v)), true)
	m.keep_shape = false
	# Roots that have come down through the roof, and a leaf where one found the light.
	m.stuff = "wood"
	for i in 9:
		var a := i * 2.4
		var top := ROOTS + Vector3(cos(a) * 0.75, 2.3, sin(a) * 0.35 + 0.2)
		var long := 1.2 + 1.5 * fposmod(i * 0.618, 1.0)
		m.tube([top, top + Vector3(0.10 * cos(a * 2.0), -long * 0.4, 0.06), top + Vector3(-0.10 * sin(a), -long * 0.75, 0.10), top + Vector3(0.16 * cos(a), -long, 0.05)], [0.055, 0.042, 0.026, 0.008], m.vary(Color("8d6a49"), 0.08), 6, 9)
	m.stuff = "leaf"
	for k in 6:
		var a := k * 1.05
		m.blade(ROOTS + Vector3(-0.45, 0.30, 0.30), Vector3(cos(a) * 0.20, 0.10 + 0.05 * (k % 2), sin(a) * 0.20), 0.07, Color("55803f"), Color("a9c66a"), 0.5, 0.0)
	m.stuff = ""


## What Fitch brought: a hatch for a table with the map on it, weighed down with whatever was in his pockets, a hammock, and
## the second go at the map up on the wall.
static func of_mapmaker(m: MeshKit) -> void:
	m.stuff = "wood"
	m.box(TABLE + Vector3(0, 0.66, 0), Vector3(1.75, 0.07, 0.92), WOOD, Vector3(0, 0.12, 0), 0.010)
	for p: Array in [[-0.62, -0.22], [0.60, -0.26], [-0.58, 0.30], [0.62, 0.24]]:
		m.box(TABLE + Vector3(p[0], 0.32, p[1]), Vector3(0.10, 0.64, 0.10), WOOD.darkened(0.2), Vector3(0, 0.12, 0), 0.008)
	m.stuff = ""
	m.surf(14, 6, func(u: float, v: float) -> Vector3:
		return TABLE + Vector3(lerpf(-0.80, 0.92, u), 0.708 + 0.05 * pow(absf(u * 2.0 - 1.0), 10.0) - 0.14 * smoothstep(0.86, 1.0, v), lerpf(-0.38, 0.52, v) - 0.10 * (u - 0.5)), Color("f6ecd2"), false, false)
	m.stuff = ""
	_island(m, TABLE + Vector3(0.04, 0.716, 0.02), Basis(Vector3.RIGHT, -PI * 0.5), 0.36)
	for p: Array in [[-0.68, -0.28, "c4744d"], [0.80, -0.32, "8fa9a6"], [-0.66, 0.30, "7a8790"]]:
		m.ball(TABLE + Vector3(p[0], 0.75, p[1]), Vector3(0.075, 0.05, 0.06), Color(p[2]), 9, 6, 0.06)
	# On the wall, with the headland rubbed out.
	var up := Transform3D(Basis(Vector3.UP, 0.34) * Basis(Vector3.RIGHT, -0.06), Vector3(-1.45, 2.62, -2.55))
	m.stuff = ""
	m.quad(up * Vector3(-0.55, 0.42, 0), up * Vector3(0.55, 0.42, 0), up * Vector3(0.55, -0.42, 0), up * Vector3(-0.55, -0.42, 0), Color("f6ecd2"), up * Vector3(0, 0, -1))
	m.stuff = ""
	_island(m, up * Vector3(0, 0, 0.012), up.basis, 0.30)
	m.ball(up * Vector3(0.30, -0.16, 0.0), Vector3(0.15, 0.09, 0.012), Color("e6d9bd"), 12, 4)
	for x: float in [-0.50, 0.50]:
		m.ball(up * Vector3(x, 0.38, 0.02), 0.028, Color("e4574a"), 7, 5)
	_hammock(m, Vector3(-2.75, 3.95, -1.35), Vector3(-0.45, 4.05, -2.25), Color("d79a34"), Color("f6ecd6"))
	_lantern(m, LAMP)


## What Mr Dace brought. He had the chair already.
static func of_holiday(m: MeshKit) -> void:
	_hammock(m, Vector3(0.35, 4.55, -2.25), Vector3(2.75, 4.35, -1.35), Color("1fa8a4"), Color("fbf6ea"))
	_ladder(m, Vector3(2.75, 0.0, -1.0), Vector3(2.45, 4.0, -1.75))
	_deck_chair(m)
	m.stuff = "clay"  # A small stove, and the kettle on it.
	m.tube([KETTLE, KETTLE + Vector3(0, 0.10, 0), KETTLE + Vector3(0, 0.34, 0), KETTLE + Vector3(0, 0.38, 0)], [0.20, 0.24, 0.21, 0.23], Color("c4744d"), 14, 8)
	m.glow = 0.8
	m.ball(KETTLE + Vector3(-0.12, 0.17, 0.16), Vector3(0.08, 0.06, 0.05), Color("ff9a4a"), 9, 6)
	m.glow = 0.0
	m.stuff = "smooth"
	m.tube([KETTLE + Vector3(0, 0.39, 0), KETTLE + Vector3(0, 0.44, 0), KETTLE + Vector3(0, 0.58, 0), KETTLE + Vector3(0, 0.64, 0)], [0.13, 0.17, 0.12, 0.03], Color("3f83a8"), 14, 8)
	m.tube([KETTLE + Vector3(-0.13, 0.46, 0.03), KETTLE + Vector3(-0.24, 0.54, 0.06), KETTLE + Vector3(-0.27, 0.62, 0.07)], [0.035, 0.026, 0.020], Color("3f83a8"), 7, 5)
	m.tube([KETTLE + Vector3(-0.09, 0.60, 0), KETTLE + Vector3(0, 0.74, 0), KETTLE + Vector3(0.09, 0.60, 0)], [0.013, 0.013, 0.013], Color("55565c"), 5, 8)
	m.stuff = ""  # The paper, folded at page four.
	for i in 3:
		m.box(Vector3(1.05, 0.02 + 0.028 * i, 0.10), Vector3(0.44, 0.026, 0.32), Color("ece3cd").darkened(0.05 * (i % 2)), Vector3(0, 0.3 + 0.22 * i, 0), 0.006)
	m.stuff = "clay"
	for p: Array in [[Vector3(1.55, 0.0, 0.62), "e4574a"], [Vector3(1.05, 0.105, 0.10), "d79a34"]]:
		m.tube([p[0], p[0] + Vector3(0, 0.02, 0), p[0] + Vector3(0, 0.12, 0)], [0.040, 0.055, 0.060], Color(p[1]), 11, 3)
	m.stuff = ""


## The island as Fitch has it, in ink: a coast, a river, and a dotted line for whatever moved.
static func _island(m: MeshKit, middle: Vector3, on: Basis, size: float) -> void:
	var ink := Color("35505c")
	var coast := []
	for i in 23:
		var a := i * TAU / 22.0
		var r := size * (0.80 + 0.17 * sin(a * 3.0 + 0.6) + 0.10 * sin(a * 7.0))
		coast.append(middle + on * Vector3(cos(a) * r * 1.35, sin(a) * r * 0.80, 0.0))
	m.tube(coast, coast.map(func(_p: Vector3) -> float: return 0.011), ink, 4, 44)
	m.tube([middle + on * Vector3(0.05, 0.12, 0) * size / 0.36, middle + on * Vector3(-0.06, -0.02, 0) * size / 0.36, middle + on * Vector3(0.03, -0.20, 0) * size / 0.36], [0.009, 0.009, 0.009], Color("3f6fb0"), 4, 8)
	for i in 7:
		var a := -0.5 + i * 0.16
		m.ball(middle + on * Vector3(cos(a) * size * 1.55, sin(a) * size * 0.95, 0.0), Vector3.ONE * 0.013, Color("c4513f"), 5, 4)


static func _hammock(m: MeshKit, a: Vector3, b: Vector3, one: Color, two: Color) -> void:
	var across := (b - a).cross(Vector3.UP).normalized()
	m.stuff = "cloth"
	m.surf(18, 8, func(u: float, v: float) -> Vector3:
		var k := lerpf(0.10, 0.90, u)
		var wide := 0.36 * sin(u * PI) + 0.05
		var side := v * 2.0 - 1.0
		return a.lerp(b, k) + across * side * wide + Vector3(0, -0.72 * sin(k * PI) + 0.17 * side * side * sin(u * PI), 0), func(_u: float, v: float, _p: Vector3) -> Color: return one if roundi(v * 8.0) % 2 else two, false, false)
	m.stuff = "rope"
	for end: Array in [[a, a.lerp(b, 0.10)], [b, a.lerp(b, 0.90)]]:
		for s: float in [-1.0, 0.0, 1.0]:
			m.stick(end[0], (end[1] as Vector3) + across * s * 0.05 + Vector3(0, -0.72 * sin(0.10 * PI), 0), 0.010, Color("d8c49a"), 5)
	m.stuff = ""


static func _ladder(m: MeshKit, foot: Vector3, top: Vector3) -> void:
	m.stuff = "wood"
	var side := (top - foot).cross(Vector3.BACK).normalized() * 0.20
	for s: float in [-1.0, 1.0]:
		m.stick(foot + side * s, top + side * s, 0.030, WOOD, 6)
	for i in 10:
		var on := foot.lerp(top, (i + 0.8) / 10.6)
		m.stick(on - side, on + side, 0.021, WOOD.darkened(0.15), 5)
	m.stuff = ""


## His chair, for once put up.
static func _deck_chair(m: MeshKit) -> void:
	var was := m.xf
	m.xf = Transform3D(Basis(Vector3.UP, STANDS.holiday[1]), STANDS.holiday[0])
	var wood := Color("c98f52")
	m.stuff = "wood"
	for s: float in [-0.36, 0.36]:
		m.stick(Vector3(s, 0.02, 0.44), Vector3(s, 1.02, -0.52), 0.026, wood, 6)
		m.stick(Vector3(s * 0.88, 0.02, -0.48), Vector3(s * 0.88, 0.52, 0.36), 0.026, wood, 6)
	for bar: Array in [[1.02, -0.52, 0.38], [0.52, 0.36, 0.34], [0.05, 0.42, 0.36], [0.05, -0.46, 0.32]]:
		m.stick(Vector3(-bar[2], bar[0], bar[1]), Vector3(bar[2], bar[0], bar[1]), 0.024, wood.darkened(0.12), 6)
	m.stuff = "cloth"
	m.surf(10, 14, func(u: float, v: float) -> Vector3:
		var on := Vector3(0, 0.52, 0.36).lerp(Vector3(0, 1.02, -0.52), v)
		return on + Vector3(lerpf(-0.31, 0.31, u), -0.30 * sin(pow(v, 0.7) * PI), 0), func(u: float, _v: float, _p: Vector3) -> Color: return Color("e4574a") if roundi(u * 10.0) % 2 else Color("fbf6ea"), false, false)
	m.stuff = ""
	m.xf = was


static func _lantern(m: MeshKit, at_: Vector3) -> void:
	m.stuff = "rope"
	m.stick(at_ + Vector3(0, 0.05, 0), at_ + Vector3(0.05, 3.4, -0.10), 0.010, Color("d8c49a"), 5)
	m.stuff = ""
	_lamp(m, at_)


## The same lamp as hangs in the small shell on Grass Shoulder.
static func _lamp(m: MeshKit, at_: Vector3) -> void:
	var was := m.xf
	m.xf = Transform3D(Basis.IDENTITY, at_)
	OldHouseModels.lamp(m, true, 0.9)
	m.xf = was


# --- What is seen through the mouth ---------------------------------------------------------------------------------------


## The sill of planks, the water, and the beach on the far side of it.
static func outside(m: MeshKit) -> void:
	m.stuff = "wood"
	for i in 6:
		m.box(Vector3(MOUTH.x + 0.02 * (i % 2), -0.05, MOUTH.z - 0.20 - 0.27 * i), Vector3(2.5, 0.07, 0.25), m.vary(TARRED.lightened(0.15), 0.06), Vector3(0, 0.02 * (i % 3), 0), 0.010)
	for i in 14:
		m.box(Vector3(MOUTH.x - 0.25 - 0.12 * i, -0.05 - 0.012 * i, MOUTH.z - 1.85 - 0.30 * i), Vector3(1.05, 0.06, 0.27), m.vary(TARRED.lightened(0.15), 0.06), Vector3(0, 0.38, 0), 0.010)
	for p: Vector2 in [Vector2(-0.1, -5.1), Vector2(-1.15, -5.6), Vector2(-1.25, -7.4), Vector2(-2.3, -7.9)]:
		m.tube([Vector3(p.x, -0.7, p.y), Vector3(p.x + 0.03, 0.55, p.y)], [0.09, 0.075], TARRED, 7, 2)
	m.stuff = ""
	m.surf(10, 8, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-9.0, 11.0, u), -0.42, lerpf(-3.4, -13.0, v)), func(_u: float, v: float, _p: Vector3) -> Color: return Color("2f8f94").lerp(Color("7fd0bd"), v), false, false)
	m.surf(24, 5, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-12.0, 14.0, u), -0.40 + 0.75 * v + 0.06 * sin(u * 21.0) * v, lerpf(-12.4, -17.0, v) + 0.4 * sin(u * 9.0)), func(_u: float, v: float, _p: Vector3) -> Color: return Color("e9c795").lerp(Color("f6dcae"), v), false, false)
	for p: Array in [[-3.6, 3.6, 0.5], [-1.2, 4.6, -0.4], [2.9, 4.1, 0.7], [5.0, 3.4, -0.6]]:
		var foot := Vector3(p[0], 0.1, -16.4)
		var top := foot + Vector3(p[2], p[1], 0)
		m.stuff = "wood"
		m.tube([foot, foot.lerp(top, 0.5) + Vector3(p[2] * 0.25, 0, 0), top], [0.16, 0.12, 0.09], Color("9a7753"), 7, 7)
		m.stuff = "leaf"
		for k in 9:
			var a: float = k * TAU / 9.0 + p[0]
			m.blade(top, Vector3(cos(a) * 1.5, 0.35, sin(a) * 0.7), 0.26, Color("3f7f4a"), Color("8dbb5a"), 1.3, 0.0)
	m.stuff = "leaf"
	for i in 16:
		m.ball(Vector3(-9.0 + i * 1.35, 0.25 + 0.35 * fposmod(i * 0.618, 1.0), -17.3), Vector3(1.0, 0.75, 0.5), Color("4f8a4a").lerp(Color("86ad55"), fposmod(i * 0.37, 1.0)), 9, 6, 0.10)
	m.stuff = ""


# --- And from the beach ---------------------------------------------------------------------------------------------------


## All of it, for tests/collect.gd. In other paints than the first the door is as it is drawn here.
static func make_all() -> void:
	outdoors(Color(Shell.PAINTS[Shell.CAME_WITH[1][0]]), false).mesh()
	outdoors(Color(Shell.PAINTS[Shell.CAME_WITH[1][0]]), true).mesh()


## The way out to it and what is in its mouth, in the space of the shell but without its tilt, and with the sea at 0.
static func outdoors(paint: Color, lived_in: bool) -> MeshKit:
	var m := MeshKit.new(241)
	front(m, paint, lived_in)
	m.xf = lies().affine_inverse() * Island.landing("long_sand")
	way(m)
	m.xf = Transform3D.IDENTITY
	return m


## Where the old shell is, in the world.
static func lies() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, YAW), LIES)


## The way out to it. In the space of the beach.
static func way(m: MeshKit) -> void:
	m.stuff = "wood"
	var curve := Curve3D.new()
	curve.bake_interval = 0.05
	for p: Vector3 in WAY:
		curve.add_point(p)
	var long := curve.get_baked_length()
	var n := int(long / 0.29)
	for i in n:
		var p := curve.sample_baked((i + 0.5) * long / n)
		var on := curve.sample_baked(minf((i + 0.5) * long / n + 0.1, long)) - curve.sample_baked(maxf((i + 0.5) * long / n - 0.1, 0.0))
		m.box(p + Vector3(0, 0.008 * (i % 3), 0), Vector3(1.10 + 0.10 * fposmod(i * 0.618, 1.0), 0.055, 0.25), m.vary(TARRED.lightened(0.20), 0.07), Vector3(0, atan2(on.x, on.z) + 0.03 * sin(i * 2.1), 0), 0.012)
	var posts := []
	for i in 4:
		var d := long * (0.40 + 0.18 * i)
		var p := curve.sample_baked(d)
		var on := (curve.sample_baked(minf(d + 0.1, long)) - curve.sample_baked(d - 0.1)).normalized()
		for s: float in [-1.0, 1.0]:
			var foot := p + Vector3(-on.z, 0, on.x) * s * 0.62
			m.tube([foot + Vector3(0, -2.3, 0), foot + Vector3(0.03, 0.62 + 0.10 * (i % 2), 0.02)], [0.10, 0.075], m.vary(TARRED, 0.05), 7, 2)
			if s > 0.0:
				posts.append(foot + Vector3(0.03, 0.56, 0.02))
	m.stuff = "rope"
	for i in posts.size() - 1:
		var a: Vector3 = posts[i]
		var b: Vector3 = posts[i + 1]
		m.tube([a, a.lerp(b, 0.5) + Vector3(0, -0.22, 0), b], [0.022, 0.022, 0.022], Color("d8c49a"), 5, 9)
	m.stuff = ""


## The floor in the mouth, with the front of somebody's house on it. In the space of the shell, without its tilt, and with
## the sea at 0. `lived_in` is once anybody is.
static func front(m: MeshKit, paint: Color, lived_in: bool) -> void:
	m.stuff = "wood"
	for i in 14:
		m.box(Vector3(0.02 * (i % 3), 0.50, 3.9 - 0.31 * i), Vector3(4.3, 0.06, 0.28), m.vary(TARRED.lightened(0.20), 0.06), Vector3(0, 0.01 * (i % 2), 0), 0.012)
	for x: float in [-1.9, 1.9]:
		m.tube([Vector3(x, -1.6, 3.7), Vector3(x, 0.9, 3.7)], [0.11, 0.09], TARRED, 7, 2)
	if not lived_in:
		m.stuff = ""
		return
	# Boards from floor to roof, as high as the mouth lets them be, a door in the paint of the shell and a window.
	for i in 13:
		var x := lerpf(-1.8, 1.8, i / 12.0)
		var high := 2.15 - 0.16 * x * x + 0.05 * sin(i * 2.7)
		m.box(Vector3(x, 0.52 + high * 0.5, 1.2), Vector3(0.29, high, 0.08), m.vary(Color("b99a72"), 0.07), Vector3(0, 0, 0.01 * sin(i * 4.0)), 0.010)
	m.box(Vector3(-0.55, 1.36, 1.27), Vector3(0.86, 1.62, 0.07), paint, Vector3.ZERO, 0.010)
	m.box(Vector3(0.90, 1.62, 1.27), Vector3(0.84, 0.74, 0.06), paint.lightened(0.25), Vector3.ZERO, 0.008)
	m.stuff = "brass"
	m.ball(Vector3(-0.24, 1.32, 1.34), 0.05, VaneModels.BRASS, 8, 6)
	m.stuff = ""
	m.glow = 1.0
	m.keep_shape = true
	for x: float in [0.72, 1.08]:
		for y: float in [1.47, 1.77]:
			m.box(Vector3(x, y, 1.31), Vector3(0.30, 0.25, 0.03), Color("ffd58c"), Vector3.ZERO, 0.0)
	m.keep_shape = false
	m.glow = 0.0
