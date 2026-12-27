extends RefCounted
## The large glasshouse, drawn a stage at a time (core/stages.gd): two long beds with a walk between them, the ribs and
## gutters over them, the panes, and a round window off a ship. What it does is in core/under_glass.gd. See FurnitureModels
## for what these constants mean.

const HEIGHT := {"large_glasshouse": 2.70}
const UNDER := {"large_glasshouse": [[0.0, 0.98, 1.98, 0.50, 0.80], [0.0, -0.98, 1.98, 0.50, 0.80], [0.0, 0.0, 1.90, 0.50, 0.25]]}
const TOUCH := {"large_glasshouse": [Vector3(-1.3, 0.15, 1.42), Vector3(0, 0.15, 1.42), Vector3(1.3, 0.15, 1.42), Vector3(-1.3, 0.15, -1.42), Vector3(0, 0.15, -1.42), Vector3(1.3, 0.15, -1.42),
	Vector3(-1.93, 0.9, 0.9), Vector3(1.93, 0.9, 0.9), Vector3(-1.93, 0.9, -0.9), Vector3(1.93, 0.9, -0.9)]}
const PAINT := {"large_glasshouse": Color("6f9f8c")}
const MATTER := {"large_glasshouse": "stone"}
const SOIL := {"large_glasshouse": 0.26}
const CEILING := {"large_glasshouse": 1.62}

const BRICK := Color("c9714f")
const CAP := Color("cdbf9f")
const COPPER := Color("b8754c")
const GREENED := Color("6fa58f")
const SEA_GLASS := [Color("7fd0c0"), Color("b5e4c4"), Color("e9f5ea"), Color("6fb3d0"), Color("f2c878")]
const LONG := 1.93  ## From the middle to either end.
const DEEP := 1.44  ## And to either side.
const EAVE := 1.50
const RISE := 1.02
const RIBS := [-1.93, -0.643, 0.643, 1.93]
const DOOR := 0.47  ## Half as wide as the way in.


## A point on the round of the roof: `side` is -1 or 1, and `k` goes from 0 at the eaves to 1 along the ridge.
static func _round(x: float, side: float, k: float, off := 0.0) -> Vector3:
	return Vector3(x, EAVE + (RISE + off) * sin(k * PI * 0.5), side * (DEEP + off) * cos(k * PI * 0.5))


## What one stage adds.
static func _large_glasshouse_up(m: MeshKit, n: int, _of: int) -> void:
	match n:
		1: _beds(m)
		2: _frame(m)
		3: _panes(m)
		4: _window(m)
	m.stuff = ""
	m.glow = 0.0


static func _beds(m: MeshKit) -> void:
	for side: float in [1.0, -1.0]:
		m.part(1 if side > 0.0 else 2, "set")
		m.stuff = "clay"
		for row in 2:  # Two courses of bricks, long ones at the foot, and a ledge of stone on top.
			var long := 4 if row == 0 else 7
			for wall: float in [0.55, 1.42]:
				for i in long:
					var wide := 2.0 * LONG / long
					m.box(Vector3(-LONG + (i + 0.5) * wide, 0.060 + 0.118 * row, side * wall), Vector3(wide - 0.020, 0.108, 0.115), m.vary(BRICK, 0.07), Vector3.ZERO, 0.008)
			for end: float in [-1.0, 1.0]:
				for i in row + 1:
					m.box(Vector3(end * (LONG - 0.055), 0.060 + 0.118 * row, side * (0.80 + 0.38 * i if row == 1 else 0.99)), Vector3(0.115, 0.108, 0.360 if row == 1 else 0.740), m.vary(BRICK, 0.07), Vector3.ZERO, 0.008)
		m.stuff = "stone"
		for wall: float in [0.55, 1.42]:
			for i in 2:
				m.box(Vector3((i - 0.5) * 1.940, 0.262, side * wall), Vector3(1.922, 0.052, 0.150), m.vary(CAP, 0.03), Vector3.ZERO, 0.008)
		for end: float in [-1.0, 1.0]:
			m.box(Vector3(end * (LONG - 0.055), 0.262, side * 0.99), Vector3(0.150, 0.052, 0.730), m.vary(CAP, 0.03), Vector3.ZERO, 0.008)
		m.stuff = "sand"
		m.surf(8, 2, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-1.82, 1.82, u), 0.250 + 0.014 * float((roundi(u * 8) + roundi(v * 2)) % 2), side * lerpf(0.60, 1.38, v if side < 0.0 else 1.0 - v)),
			func(_u: float, _v: float, _p: Vector3) -> Color: return Color("5b3d2d"), false, true)
	m.stuff = "stone"
	m.part(3, "set")
	for i in 4:  # The walk between them.
		m.box(Vector3(-1.425 + i * 0.95, 0.014, 0.0), Vector3(0.90, 0.030, 0.90), m.vary(Color("cdbf9f") if i % 2 == 0 else Color("bfae90"), 0.04), Vector3.ZERO, 0.010)


static func _frame(m: MeshKit) -> void:
	var paint: Color = PAINT.large_glasshouse
	m.stuff = "wood"
	m.part(1, "post")
	for x: float in RIBS:
		for side: float in [-1.0, 1.0]:
			m.stick(Vector3(x, 0.28, side * DEEP), Vector3(x, EAVE, side * DEEP), 0.036, paint, 6)
	m.part(2, "lay")
	for x: float in RIBS:
		for side: float in [-1.0, 1.0]:
			m.tube(range(7).map(func(i: int) -> Vector3: return _round(x, side, i / 6.0)), [0.036, 0.036, 0.034, 0.034, 0.032, 0.032, 0.032], paint, 5, 7)
	m.stick(_round(-LONG - 0.02, 1, 1.0), _round(LONG + 0.02, 1, 1.0), 0.046, paint.lightened(0.10), 7)
	for side: float in [-1.0, 1.0]:
		m.stick(_round(-LONG, side, 0.55), _round(LONG, side, 0.55), 0.020, paint.lightened(0.08), 5)
	m.part(3, "post")
	for end: float in [-LONG, LONG]:  # A way in at each end, with a round head.
		for side: float in [-1.0, 1.0]:
			m.stick(Vector3(end, 0.02, side * DOOR), Vector3(end, 1.72, side * DOOR), 0.030, paint, 6)
			m.stick(Vector3(end, EAVE, side * DOOR), Vector3(end, EAVE, side * DEEP), 0.024, paint, 5)
		m.tube(range(7).map(func(i: int) -> Vector3: return Vector3(end, 1.72 + 0.24 * sin(i * PI / 6.0), DOOR * cos(i * PI / 6.0))), [0.030, 0.030, 0.030, 0.030, 0.030, 0.030, 0.030], paint, 5, 7)
	m.part(4, "hang")
	m.stuff = "brass"
	for side: float in [-1.0, 1.0]:  # The gutters, and what they lead down into each bed.
		m.tube([Vector3(-LONG - 0.02, EAVE + 0.03, side * (DEEP + 0.012)), Vector3(LONG + 0.02, EAVE - 0.01, side * (DEEP + 0.012))], [0.044, 0.044], func(u: float, _v: float, p: Vector3) -> Color: return COPPER.lerp(GREENED, 0.35 * smoothstep(0.2, 0.9, absf(sin(p.x * 3.1 + u)))), 6, 5)
		m.tube([Vector3(LONG - 0.10, EAVE - 0.03, side * (DEEP + 0.02)), Vector3(LONG - 0.10, 0.62, side * (DEEP - 0.05)), Vector3(LONG - 0.14, 0.42, side * (DEEP - 0.14))], [0.028, 0.028, 0.028], COPPER, 5, 4)
		m.tube([Vector3(LONG - 0.14, 0.42, side * (DEEP - 0.14)), Vector3(-LONG + 0.16, 0.40, side * (DEEP - 0.14))], [0.020, 0.020], COPPER, 4, 1)


## One pane, a little smaller than its place, so the light and the ribs show round it. Seen from both sides.
static func _pane(m: MeshKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	var middle := (a + b + c + d) * 0.25
	var p := [a, b, c, d].map(func(v: Vector3) -> Vector3: return v + (middle - v).normalized() * 0.032)
	var across := (b - a).cross(d - a).normalized()
	m.quad(p[0], p[1], p[2], p[3], color, middle - across)
	m.quad(p[0], p[1], p[2], p[3], color, middle + across)


static func _color(i: int) -> Color:
	return SEA_GLASS[posmod(i * 2 + i / 5, 5)]


## Sea glass along the top and over the ends. Below, the bays are left open on both sides, or nobody could see what grows.
static func _panes(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.glow = 0.30
	var n := 0
	for side: float in [-1.0, 1.0]:
		m.part(1 if side < 0.0 else 2, "light")
		for bay in 3:
			for half in 2:
				var x := lerpf(RIBS[bay], RIBS[bay + 1], half * 0.5)
				var to := lerpf(RIBS[bay], RIBS[bay + 1], (half + 1) * 0.5)
				for row: Array in [[0.57, 0.77], [0.77, 0.985]]:
					_pane(m, _round(x, side, row[0]), _round(to, side, row[0]), _round(to, side, row[1]), _round(x, side, row[1]), _color(n))
					n += 1
	m.part(3, "light")
	for end: float in [-LONG, LONG]:
		for side: float in [-1.0, 1.0]:
			for i in 3:  # Like a fan, from the side of the door up to the ridge.
				var a := _round(end, side, 0.04 + 0.30 * i)
				var b := _round(end, side, 0.34 + 0.30 * i)
				var low: Array = [Vector3(end, EAVE + 0.02, side * 0.52), Vector3(end, 1.76, side * 0.50), Vector3(end, 1.95, side * 0.28), Vector3(end, 2.00, side * 0.06)]
				_pane(m, low[i], a, b, low[i + 1], _color(n))
				n += 1


## Where the round window sits: over the way in, at the end that is seen when the game opens.
const ROUND := Vector3(-LONG - 0.006, 2.24, 0)


static func _window(m: MeshKit) -> void:
	m.part(1, "hang")
	round_window(m, Transform3D(Basis(Vector3.UP, -PI * 0.5), ROUND), 0.235)
	m.stuff = "wood"
	for i in 3:  # Little wooden points along the ridge.
		var x := (i - 1) * 1.28
		m.part(2 + i, "hang")
		m.stick(_round(x, 1, 1.0), _round(x, 1, 1.0) + Vector3(0, 0.15, 0), 0.020, PAINT.large_glasshouse.lightened(0.10), 5)
		m.ball(_round(x, 1, 1.0) + Vector3(0, 0.155, 0), 0.034, HomeKit.BRASS, 5, 3)


## Off a ship: a rim of brass with its bolts, and in it four lights, two like the sea and two like a low sun. It faces +z of `where`.
static func round_window(m: MeshKit, where: Transform3D, radius: float) -> void:
	var on := func(a: float, out: float, forth: float) -> Vector3: return where * Vector3(cos(a) * out, sin(a) * out, forth)
	m.stuff = "brass"
	m.tube(range(17).map(func(i: int) -> Vector3: return on.call(i * TAU / 16.0, radius, 0.0)), range(17).map(func(_i: int) -> float: return radius * 0.17), HomeKit.BRASS, 5, 16)
	for i in 4:
		m.ball(on.call((i + 0.5) * TAU / 4.0, radius, radius * 0.15), radius * 0.085, HomeKit.BRASS.darkened(0.25), 5, 3)
	for i in 2:  # The cross between the lights.
		m.stick(on.call(i * PI * 0.5, radius, 0.0), on.call(i * PI * 0.5 + PI, radius, 0.0), radius * 0.075, HomeKit.BRASS, 5)
	m.stuff = "smooth"
	m.glow = 0.45
	for face: float in [-1.0, 1.0]:
		for i in 12:
			var a := i * TAU / 12.0
			var b := (i + 1) * TAU / 12.0
			var out := radius * 0.92
			var forth := radius * 0.05 * face
			m.quad(where * Vector3(0, 0, forth), on.call(a, out, forth), on.call((a + b) * 0.5, out, forth), on.call(b, out, forth), Color("7fd0c0") if i / 3 % 2 == 0 else Color("fff0c4"), where * Vector3(0, 0, -face))
	m.glow = 0.0


static func room(_thing: Dictionary) -> Vector2:
	return Vector2(SOIL.large_glasshouse, 0.86)
