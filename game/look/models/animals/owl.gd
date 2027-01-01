extends RefCounted
## Small owls: a round head that goes nearly all the way round, both eyes in front, and no noise at all. The boobooks have
## a plain brown face with dark goggles. The barn and sooty owls have a dished heart of a face and little dark eyes.

const KINDS := [
	{"id": "boobook", "name": "Southern boobook", "back": "6f5644", "belly": "a5866c", "mark": "ece2d0", "wing": "664e3e", "bar": "a08870", "face": "a78f78", "patch": "42312a", "brow": "e9dfcd", "ruff": "7a604c", "bill": "4a474c", "eye": "a9ad72", "leg": "b39a80"},
	{"id": "barn", "name": "Barn owl", "back": "b99b78", "belly": "f7f2e7", "mark": "4f4038", "wing": "bd9f7b", "bar": "9a979a", "face": "fbf7ee", "patch": "d9c3a8", "brow": "fbf7ee", "ruff": "a5805f", "bill": "dcc9ae", "eye": "", "leg": "f1eadc", "tyto": true},
	{"id": "sooty", "name": "Lesser sooty owl", "back": "4b474d", "belly": "77727a", "mark": "eeebe4", "wing": "49454c", "bar": "6b6770", "face": "b9b4b4", "patch": "5a545a", "brow": "d2cecb", "ruff": "2f2b32", "bill": "cbbda6", "eye": "", "leg": "8d878a", "tyto": true},
	{"id": "red_boobook", "name": "Red boobook", "back": "6f4a3e", "belly": "8f6757", "mark": "e4c9ae", "wing": "66443a", "bar": "8f6a5a", "face": "957060", "patch": "38221e", "brow": "b28e78", "ruff": "6a3e30", "bill": "4a474c", "eye": "b4b47c", "leg": "9a705a"},
]
const ABOUT := {"size": 0.40, "coat": "feather", "speed": 3.0, "gait": "skip", "stride": 0.16, "leap": 0.025, "flap": {"rate": 2.0, "high": 0.7, "low": 0.45, "glide": 0.55, "rhythm": 0.28}, "perch": true}
const LEAN := 1.05  ## How far it tips forward to fly.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var tyto: bool = k.get("tyto", false)
	var barn: bool = k.id == "barn"
	var back := Color(k.back)
	var belly := Color(k.belly)
	var mark := Color(k.mark)
	var wing := Color(k.wing)
	var bar := Color(k.bar)
	var m := a.kit
	a.joint("body", Vector3(0, 0.090, -0.020))
	var skin := m.points.size()
	var coat := func(u: float, v: float, p: Vector3) -> Color:
		var up := Figure.up_of(u)
		var c := belly.lerp(back, smoothstep(-0.10, 0.45, up))
		if barn:  # Gold washed with grey, and only behind.
			return belly.lerp(back.lerp(bar, 0.80 * smoothstep(0.0, 0.7, sin(p.y * 60.0 + u * 30.0))), smoothstep(0.10, 0.45, up))
		return c.lerp(back, 0.35 * smoothstep(0.2, 0.8, sin(p.y * 90.0 + u * 44.0)) + 0.35 * smoothstep(0.75, 1.0, v))
	# Upright, broad at the shoulder. The heart-faced ones are slimmer and stand taller.
	if tyto:
		a.loft([Vector3(0, 0.070, -0.040), Vector3(0, 0.125, -0.018), Vector3(0, 0.205, 0.000), Vector3(0, 0.275, 0.002)],
				[Vector2(0.036, 0.034), Vector2(0.062, 0.056), Vector2(0.077, 0.068), Vector2(0.058, 0.052)], coat, 14, 9)
	else:
		a.loft([Vector3(0, 0.036, -0.034), Vector3(0, 0.105, -0.014), Vector3(0, 0.200, 0.000), Vector3(0, 0.275, 0.002)],
				[Vector2(0.044, 0.038), Vector2(0.076, 0.068), Vector2(0.084, 0.074), Vector2(0.064, 0.056)], coat, 14, 9)
	for row in 5:
		for i in 7:
			var u := (i - 3) * 0.062 + (0.031 if row % 2 else 0.0)
			if absf(u) > 0.20 or (barn and (i + row) % 2 == 0):
				continue
			var size := Vector2(0.0036, 0.0042) if barn else (Vector2(0.0056, 0.0066) if tyto else Vector2(0.0072, 0.0105))
			_mark(m, skin, 14, fposmod(u, 1.0), 4.4 + row * 1.6 + 0.4 * (i % 2), size, mark, 5)
	for i in 6 if not barn and k.id != "red_boobook" else 0:  # The red one has few spots above.
		_mark(m, skin, 14, 0.44 + 0.12 * (i % 2), 5.5 + 2.6 * (i / 2), Vector2(0.0050, 0.0056), mark, 5)
	# A big round head, and a face laid on the front of it.
	var mid := Vector3(0, 0.318, 0.0)
	a.joint("head", Vector3(0, 0.270, 0.0), "body")
	m.glow = Figure.FACE
	var crown := m.points.size()
	a.loft([mid + Vector3(0, 0, -0.054), mid + Vector3(0, 0.004, 0.0), mid + Vector3(0, 0, 0.030)], [Vector2(0.056, 0.052), Vector2(0.080, 0.074), Vector2(0.068, 0.064)],
			func(u: float, v: float, p: Vector3) -> Color: return Color(k.ruff).lerp(back, smoothstep(1.0, 0.75, v)).lerp(belly, (0.0 if tyto and not barn else 0.55) * smoothstep(-0.55, -0.95, Figure.up_of(u))), 14, 6, Vector3.RIGHT, 0.42)
	if tyto:
		for i in 8:
			_mark(m, crown, 14, 0.5 + (i % 4 - 1.5) * 0.085, 4.0 + 2.6 * (i / 4) + 0.8 * (i % 2), Vector2(0.0028, 0.0032) if barn else Vector2(0.0042, 0.0046), mark if not barn or i % 2 else Color("f3ece0"), 5)
	var face := Color(k.face)
	var patch := Color(k.patch)
	var brow := Color(k.brow)
	var ruff := Color(k.ruff)
	var eye := Vector3(0.0285, 0.006, 0) if tyto else Vector3(0.0330, 0.008, 0)
	var deep := func(x: float, y: float) -> float:  # How far forward the face is at a place on it.
		if tyto:  # Dished on both sides of a ridge.
			return 0.068 + 0.010 * exp(-x * x / 0.00011) * smoothstep(0.050, 0.010, absf(y)) - 0.010 * smoothstep(0.02, 0.07, absf(y)) * absf(y) / 0.05
		return 0.079 - 4.6 * (x * x + y * y)
	var row_at := [0.0, 0.18, 0.36, 0.54, 0.72, 0.88, 1.0, 1.05, 1.02]
	a.sheet(24, 8, func(u: float, v: float) -> Vector3:
		var turn := u * TAU  # 0 is straight up.
		var j := roundi(v * 8.0)
		var top := maxf(cos(turn), 0.0)
		var under := maxf(-cos(turn), 0.0)
		var r := 0.0635 - 0.021 * pow(top, 14.0) + 0.004 * pow(under, 6.0) - 0.006 * pow(under, 2.0) * absf(sin(turn)) * 2.0 if tyto else 0.0600 + 0.002 * under
		r *= row_at[j]
		var x := sin(turn) * r
		var y := cos(turn) * r
		var z: float = deep.call(x, y)
		if j >= 6:
			z += [0.004 if tyto else -0.001, -0.002, -0.026][j - 6]
		return mid + Vector3(x, y, z), func(_u: float, v: float, p: Vector3) -> Color:
			var j := roundi(v * 8.0)
			var x := absf(p.x)
			var y := p.y - mid.y
			if j >= (6 if tyto else 7):
				return ruff
			var off := Vector2(x - eye.x, y - eye.y)
			if barn:
				return face.lerp(patch, 0.55 * smoothstep(0.020, 0.012, off.length()) * smoothstep(0.036, 0.018, x))
			if tyto:  # Silver, sooty round the eyes.
				return face.lerp(patch, 0.85 * smoothstep(0.034, 0.014, off.length())).lerp(brow, 0.5 * smoothstep(0.045, 0.06, Vector2(x, y).length()))
			# Dark goggles that run back, and a pale cross between them.
			var c := face.lerp(patch, smoothstep(0.034, 0.022, (off * Vector2(0.72 if off.x > 0.0 else 1.0, 1.0)).length()))
			return c.lerp(brow, 0.95 * smoothstep(0.012, 0.004, absf(x - 0.004 - absf(y - 0.004) * 0.42))))
	# Bill: small, hooked, and pointing down.
	var nose := mid + Vector3(0, 0, deep.call(0.0, 0.0))
	if tyto:
		a.loft([nose + Vector3(0, -0.006, -0.004), nose + Vector3(0, -0.020, 0.004), nose + Vector3(0, -0.035, -0.002)], [Vector2(0.0060, 0.006), Vector2(0.0080, 0.008), Vector2(0.0022, 0.003)], Color(k.bill), 8, 5)
	else:
		a.loft([nose + Vector3(0, 0.002, -0.006), nose + Vector3(0, -0.012, 0.007), nose + Vector3(0, -0.028, 0.000)], [Vector2(0.0085, 0.007), Vector2(0.0100, 0.010), Vector2(0.0022, 0.003)], func(_u: float, v: float, _p: Vector3) -> Color: return Color("8f98a0").lerp(Color(k.bill), smoothstep(0.05, 0.4, v)), 8, 5)
	a.joint("eyes", mid + Vector3(0, eye.y, deep.call(eye.x, eye.y)), "head")
	for s: float in [-1.0, 1.0]:
		var out := Vector3(0.30 * s, 0.02, 1.0).normalized()
		var size := 0.0145 if tyto else 0.0190
		var at := mid + Vector3(eye.x * s, eye.y, float(deep.call(eye.x, eye.y)) - size * 0.55)
		_eye(m, at, out, size, Color("3a2a28") if tyto else Color(k.eye), 0.62 if tyto else 0.76, Color("2a2024"))
		m.ball(at + out * size * 0.94 + Vector3(-0.10 * s, 0.36, 0) * size, size * 0.20, Figure.GLINT, 4, 2)
	m.glow = 0.0
	# Wings.
	var feathers := func(along: float, across: float) -> Color:
		if barn:
			return wing.lerp(bar, 0.85 * smoothstep(-0.1, 0.6, sin(along * 26.0 + across * 6.0))).lerp(belly, 0.55 * smoothstep(0.45, 0.95, across))
		return wing.lerp(bar, 0.75 * smoothstep(0.35, 0.75, sin(along * 40.0)) * smoothstep(0.1, 0.4, across))
	for s: float in [-1.0, 1.0]:
		var w := 0.0 if tyto else 0.006
		var from := m.points.size()
		Plumage.folded(a, s, [Vector3(0.060 + w, 0.262, 0.004), Vector3(0.074 + w, 0.195, -0.014), Vector3(0.054 + w, 0.115, -0.056), Vector3(0.020, 0.048 if tyto else 0.056, -0.100)],
				[Vector2(0.013, 0.030), Vector2(0.017, 0.050), Vector2(0.017, 0.040), Vector2(0.006, 0.012)],
				func(u: float, v: float, _p: Vector3) -> Color: return feathers.call(v * 0.9, 0.42 - 0.42 * Figure.up_of(u)), 9, 7)
		var middle := 0.25 if s > 0 else 0.75
		for i in range(0, 12, 3 if k.id == "red_boobook" else 1):
			var u: float = middle + s * float([0.10, 0.0, -0.08][i % 3])
			var size := Vector2(0.0040, 0.0044) if barn else Vector2(0.0056, 0.0062) if tyto else ([Vector2(0.0090, 0.0100), Vector2(0.0058, 0.0066), Vector2(0.0050, 0.0056)][i % 3] as Vector2)
			_mark(m, from, 9, u, 2.8 + i * 0.52, size, (Color("f3ece0") if i % 2 else mark) if barn else mark, 5)
		Plumage.spread(a, s, Vector3(0.046, 0.232, -0.004), 0.44 if tyto else 0.38, 0.185, func(along: float, across: float, _p: Vector3) -> Color:
			return feathers.call(along, across), 0.06, 0.08, 0, 12, 3)
		if tyto:
			Plumage.leg(a, s, Vector3(0.026, 0.092, -0.012), Vector3(0.030, 0, 0.012), 0.0095, 0.034, Color(k.leg), 0.022, belly)
		else:
			Plumage.leg(a, s, Vector3(0.030, 0.062, -0.004), Vector3(0.034, 0, 0.014), 0.0105, 0.034, Color(k.leg))
	Plumage.tail(a, Vector3(0, 0.090, -0.050), Vector3(0, 0.022, -0.128), 0.050, 0.072, func(_x: float, y: float, _p: Vector3) -> Color:
		return wing.lerp(bar, 0.8 * smoothstep(0.1, 0.6, sin(y * 25.0))), 0.35, 6, 6)


## Half a ball looking along `out`, with a dark rim, the iris and a round pupil in crisp rings.
static func _eye(m: MeshKit, at: Vector3, out: Vector3, size: float, iris: Color, pupil: float, rim: Color) -> void:
	var side := Vector3.UP.cross(out).normalized()
	var up := out.cross(side)
	var rings := [0.0, pupil * 0.97, pupil * 1.03, 1.05, 1.12, 1.75]  # Angles from the middle.
	var paint := [Figure.DARK, Figure.DARK, iris.darkened(0.12), iris, rim, rim]
	m.surf(14, 5, func(u: float, v: float) -> Vector3:
		var r: float = rings[roundi(v * 5.0)]
		return at + (out * cos(r) + (side * cos(u * TAU) + up * sin(u * TAU)) * sin(r)) * size, func(_u: float, v: float, _p: Vector3) -> Color: return paint[roundi(v * 5.0)], true)


## A small flat mark on a surface drawn just before: `from` is its first point, `nu` its points round. `row` counts along it.
static func _mark(m: MeshKit, from: int, nu: int, u: float, row: float, size: Vector2, color: Color, sides := 4) -> void:
	var i := mini(int(u * nu), nu - 1)
	var j := int(row)
	var k := from + j * (nu + 1) + i
	var f := u * nu - i
	var g := row - j
	var up := m.points[k + nu + 1] - m.points[k]
	var at := m.points[k].lerp(m.points[k + 1], f).lerp(m.points[k + nu + 1].lerp(m.points[k + nu + 2], f), g)
	var out := m.normals[k].lerp(m.normals[k + 1], f).lerp(m.normals[k + nu + 1].lerp(m.normals[k + nu + 2], f), g).normalized()
	up = (up - out * up.dot(out)).normalized()
	var side := up.cross(out)
	m.surf(sides, 1, func(x: float, y: float) -> Vector3:
		return at + (side * cos(x * TAU) * size.x + up * sin(x * TAU) * size.y) * y + out * lerpf(0.0030, 0.0002, y), color, true)


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"habit":  # Looks behind itself without moving its feet, comes back, then bobs about to judge how far off something is.
			a.open_wings(0.0)
			a.breathe("body", 0.014, 0.3)
			var beat := fposmod(t, 9.0)
			var n := floorf(t / 9.0)
			var way := 1.0 if int(n) % 2 == 0 else -1.0
			var round_ := smoothstep(0.3, 1.9, beat) * smoothstep(4.6, 3.2, beat)
			a.tilt("head", Vector3(0, 2.75 * way * round_, 0))
			var bob := Animal.during(beat, 4.9, 8.4, 0.4)
			var go := (beat - 4.9) * 3.4
			a.slide("head", Vector3(0.018 * sin(go), 0.008 * sin(go * 2.0) - 0.004, 0.006) * bob)
			a.tilt("head", Vector3(0, 0, 0.16 * sin(go) * bob))
			a.tilt("body", Vector3(0.10, 0, -0.09 * sin(go)) * bob)
		"gentle":  # Looks at you, and closes both eyes slowly.
			a.open_wings(0.0)
			a.breathe("body", 0.02, 0.25)
			var k := Animal.during(t, 0.0, 3.9, 0.5)
			a.watch("head", 0.85 * k)
			a.swell("eyes", Vector3(1.0, lerpf(1.0, 0.10, Animal.during(t, 0.6, 3.5, 0.9)), 1.0))
			a.tilt("head", Vector3(0.10 * Animal.during(t, 0.6, 3.6, 0.9), 0, 0.10 * k))
			a.swell("body", Vector3(1.0 + 0.05 * k, 1.0, 1.0 + 0.05 * k))
		"fly":
			a.usual(what, t)
			a.tilt("body", Vector3(LEAN, 0, 0))
			a.tilt("head", Vector3(-LEAN * 0.92, 0, 0))
			a.tilt("tail", Vector3(-0.20, 0, 0))
			for part: String in ["wing_l", "wing_r"]:
				a.tilt(part, Vector3(-LEAN * 0.96, 0, 0))
		"sleep":
			a.open_wings(0.0)
			a.shut = true
			a.breathe("body", 0.026, 0.2)
			a.swell("body", Vector3(1.04, 0.98, 1.04))
			a.tilt("head", Vector3(0.03, 0.12, 0.05))
			a.slide("head", Vector3(0, 0, 0.004))
		"rest":  # A long look one way, then a long look another.
			a.open_wings(0.0)
			a.breathe("body", 0.016, 0.3)
			a.glance("head", 1.25, 3.0, 0.12)
			a.watch("head", 0.6 * a.ease_)
		_:
			a.usual(what, t)
