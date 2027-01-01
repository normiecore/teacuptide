extends RefCounted
## A tawny frogmouth: a broken branch with a very wide mouth. No neck, great amber eyes, bristles over the bill, tiny feet.

const KINDS := [
	{"id": "silver", "name": "Silver-grey", "back": "96908e", "belly": "c2bdb7", "band": "ece7dc", "streak": "2f2a2f", "blot": "5b5659", "bill": "6d6a68", "eye": "e8a22c"},
	{"id": "rufous", "name": "Rufous", "back": "8f6450", "belly": "b79680", "band": "e6d0b8", "streak": "4a2c25", "blot": "75503f", "bill": "77695e", "eye": "e8a22c"},
	{"id": "marbled", "name": "Marbled", "back": "7d675a", "belly": "bfae9e", "band": "e9dfcf", "streak": "35292a", "blot": "8a5540", "bill": "7a7067", "eye": "efb23a"},
	{"id": "chick", "name": "White chick", "back": "f1ede4", "belly": "fbf7ee", "band": "fdfaf2", "streak": "c9c2bb", "blot": "dcd6cd", "bill": "8d8580", "eye": "e2a63e"},
]
const ABOUT := {"size": 0.42, "coat": "feather", "speed": 2.6, "gait": "skip", "stride": 0.14, "leap": 0.02, "flap": {"rate": 2.3, "high": 0.75, "low": 0.45, "glide": 0.5}, "perch": true}
const LEAN := 1.0  ## How far it tips forward to fly.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var back := Color(k.back)
	var belly := Color(k.belly)
	var band := Color(k.band)
	var streak := Color(k.streak)
	var blot := Color(k.blot)
	var chick: bool = k.id == "chick"
	var marbled: bool = k.id == "marbled"
	var m := a.kit
	# Bark: soft cross-bars and blotches, darker behind.
	var bark := func(u: float, v: float, p: Vector3) -> Color:
		var c := belly.lerp(back, smoothstep(-0.45, 0.35, Figure.up_of(u)))
		if chick:
			return c.lerp(blot, 0.35 * smoothstep(0.2, 1.0, Figure.up_of(u)))
		c = c.lerp(blot, (0.62 if marbled else 0.30) * smoothstep(0.25, 0.75, sin(p.y * 95.0 + sin(u * TAU * 3.0) * 1.8) * sin(u * TAU * 4.0 + p.y * 40.0)))
		return c.lerp(band, (0.55 if marbled else 0.28) * smoothstep(0.2, 0.8, sin(p.y * 120.0 + u * 50.0) * cos(u * TAU * 5.0 + 1.0)))
	# An upright post of a body, no neck at all.
	a.joint("body", Vector3(0, 0.075, -0.015))
	var skin := m.points.size()
	if chick:
		a.loft([Vector3(0, 0.036, -0.012), Vector3(0, 0.085, 0.0), Vector3(0, 0.140, 0.004), Vector3(0, 0.185, 0.004)],
				[Vector2(0.052, 0.050), Vector2(0.084, 0.080), Vector2(0.080, 0.075), Vector2(0.062, 0.058)], bark, 14, 8)
	else:
		a.loft([Vector3(0, 0.036, -0.030), Vector3(0, 0.110, -0.012), Vector3(0, 0.205, 0.004), Vector3(0, 0.285, 0.006), Vector3(0, 0.335, 0.002)],
				[Vector2(0.050, 0.040), Vector3(0.074, 0.062, 0.062), Vector3(0.083, 0.072, 0.070), Vector3(0.080, 0.066, 0.062), Vector2(0.066, 0.052)], bark, 14, 11)
		# Fine dark streaks down the breast and back, like cracks in bark.
		for row in 4:
			for i in 7:
				var u := (i - 3) * 0.062 + (0.031 if row % 2 else 0.0)
				if absf(u) < 0.22:
					_mark(m, skin, 14, fposmod(u, 1.0), 5.6 + row * 2.4 + 0.5 * (i % 2), Vector2(0.0030, 0.0200), streak)
		for i in 9:
			_mark(m, skin, 14, 0.42 + 0.08 * (i % 3), 5.5 + 3.0 * (i / 3) + (i % 2) * 0.8, Vector2(0.0040, 0.0170), streak)
	# The head is as wide as the body and flat on top.
	var h := Vector3(0, -0.150, 0) if chick else Vector3.ZERO
	a.joint("head", Vector3(0, 0.315, 0.0) + h, "body")
	m.glow = Figure.FACE
	var crown := m.points.size()
	a.loft([Vector3(0, 0.350, -0.050) + h, Vector3(0, 0.356, 0.000) + h, Vector3(0, 0.346, 0.050) + h, Vector3(0, 0.338, 0.072) + h],
			[Vector2(0.056, 0.048), Vector3(0.086, 0.062, 0.060), Vector3(0.074, 0.044, 0.044), Vector3(0.054, 0.026, 0.028)],
			func(u: float, v: float, p: Vector3) -> Color:
				var c: Color = bark.call(u, v, p)
				var up := Figure.up_of(u)
				# A pale brow over the eye and a dark line behind it.
				c = c.lerp(band, 0.65 * smoothstep(0.24, 0.08, absf(up - 0.52)) * smoothstep(0.35, 0.60, v))
				return c.lerp(streak, (0.15 if chick else 0.55) * smoothstep(0.22, 0.06, absf(up + 0.08)) * smoothstep(0.62, 0.45, v) * smoothstep(0.15, 0.3, v)), 14, 7)
	if not chick:
		for i in 9:
			_mark(m, crown, 14, 0.5 + (i % 3 - 1) * 0.085, 3.6 + 2.0 * (i / 3) + 0.7 * (i % 2), Vector2(0.0035, 0.0130), streak)
	# The bill: a broad flat scoop with a small hook, half hidden by bristles.
	var horn := Color(k.bill)
	var short := 0.72 if chick else 1.0
	a.loft([Vector3(0, 0.334, 0.055) + h, Vector3(0, 0.333, 0.055 + 0.032 * short) + h, Vector3(0, 0.324, 0.055 + 0.060 * short) + h, Vector3(0, 0.313, 0.055 + 0.070 * short) + h],
			[Vector3(0.062, 0.026, 0.004), Vector3(0.053, 0.021, 0.005), Vector3(0.026, 0.014, 0.006), Vector3(0.007, 0.007, 0.006)], func(_u: float, v: float, _p: Vector3) -> Color: return horn.lerp(streak, 0.45 * smoothstep(0.7, 1.0, v)), 9, 6)
	a.joint("jaw", Vector3(0, 0.328, 0.030) + h, "head")
	a.loft([Vector3(0, 0.326, 0.040) + h, Vector3(0, 0.323, 0.055 + 0.030 * short) + h, Vector3(0, 0.317, 0.055 + 0.056 * short) + h],
			[Vector3(0.061, 0.004, 0.020), Vector3(0.050, 0.004, 0.015), Vector3(0.018, 0.003, 0.006)], horn.lerp(belly, 0.35), 8, 3)
	a.on("head")
	# The bristles are one fan with a ragged edge, leaning out over the bill.
	var fan := 0.55 if chick else 1.0
	a.sheet(12, 3, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var long := (1.0 if roundi(u * 12.0) % 2 else 0.70) * (1.0 - 0.30 * x * x) * fan
		return Vector3(x * (0.036 + 0.012 * v), 0.353 - 0.008 * x * x + 0.034 * long * sin(v * 1.5), 0.060 - 0.014 * x * x + 0.036 * long * v * v) + h,
		func(_u: float, v: float, _p: Vector3) -> Color: return blot.lerp(band, smoothstep(0.2, 0.9, v) * 0.8))
	# Eyes, each on its own joint, so that it can open one.
	a.joint("eyes", Vector3(0, 0.352, 0.048) + h, "head")
	for s: float in [-1.0, 1.0]:
		var at := Vector3(0.0570 * s, 0.350, 0.044) + h
		var out := Vector3(0.74 * s, 0.08, 0.66).normalized()
		a.joint("eye_l" if s < 0.0 else "eye_r", at, "eyes")
		_eye(m, at, out, 0.0250, Color(k.eye), 0.50)
		m.ball(at + out * 0.0225 + Vector3(0, 0.0085, 0), 0.0045, Figure.GLINT, 4, 2)
	a.on("head")
	for s: float in [] if chick else [-1.0, 1.0]:  # A heavy level brow.
		m.tube([Vector3(0.082 * s, 0.364, 0.018) + h, Vector3(0.071 * s, 0.373, 0.050) + h, Vector3(0.040 * s, 0.366, 0.070) + h], [0.006, 0.0095, 0.006], back.lerp(band, 0.55), 5, 3)
	m.glow = 0.0
	# Wings: a pale line along the shoulder, dark bars at the edge.
	var feathers := func(along: float, across: float) -> Color:
		if chick:
			return belly.lerp(blot, 0.4 * across + 0.2 * along)
		var c := back.lerp(blot, 0.55 * smoothstep(0.1, 0.7, sin(along * 34.0 + across * 5.0)))
		if marbled:
			c = c.lerp(band, 0.55 * smoothstep(0.45, 0.8, sin(along * 23.0 + 2.0) * sin(across * 14.0)))
		return c.lerp(streak, 0.45 * smoothstep(0.5, 0.9, sin(along * 27.0 + 1.0)) * smoothstep(0.35, 0.7, across))
	for s: float in [-1.0, 1.0]:
		var fold := [Vector3(0.056, 0.160, 0.010), Vector3(0.074, 0.115, -0.018), Vector3(0.052, 0.062, -0.050)] if chick else \
				[Vector3(0.066, 0.292, 0.006), Vector3(0.078, 0.215, -0.014), Vector3(0.056, 0.125, -0.052), Vector3(0.026, 0.050, -0.100)]
		var wide := [Vector2(0.010, 0.024), Vector2(0.018, 0.040), Vector2(0.008, 0.016)] if chick else \
				[Vector2(0.014, 0.030), Vector2(0.017, 0.054), Vector2(0.018, 0.042), Vector2(0.006, 0.012)]
		var wing := m.points.size()
		Plumage.folded(a, s, fold, wide, func(u: float, v: float, _p: Vector3) -> Color:
			var up := Figure.up_of(u)
			var c: Color = feathers.call(v, 0.5 - up * 0.5)
			return c.lerp(band, 0.75 * smoothstep(0.35, 0.65, absf(up - 0.05) + 0.45) * smoothstep(0.55, 0.25, absf(up - 0.35)) * smoothstep(0.55, 0.30, v)), 9, 8)
		if not chick:
			for i in 7:
				_mark(m, wing, 9, (0.25 if s > 0 else 0.75) + 0.055 * s * (1 if i % 2 else -1), 3.6 + i * 0.95, Vector2(0.0036, 0.0170), streak)
			for i in 6:  # The pale line down the shoulder.
				_mark(m, wing, 9, (0.36 if s > 0 else 0.64), 2.6 + i * 0.85, Vector2(0.0075, 0.0110), band, 5)
		Plumage.spread(a, s, Vector3(0.045, 0.140, 0.0) if chick else Vector3(0.050, 0.255, -0.004), 0.20 if chick else 0.36, 0.13 if chick else 0.20, func(along: float, across: float, _p: Vector3) -> Color:
			var c: Color = feathers.call(along, across)
			return c.lerp(band, 0.45 * smoothstep(0.30, 0.10, absf(across - 0.35)) * smoothstep(0.75, 0.4, along)), 0.08, 0.10, 0, 12, 4)
		Plumage.leg(a, s, Vector3(0.030, 0.045, 0.004), Vector3(0.032, 0, 0.016), 0.0085, 0.032, Color("8b7f72"))
	# Tail: long and barred, hanging close behind.
	Plumage.tail(a, Vector3(0, 0.085, -0.045), Vector3(0, 0.030, -0.085) if chick else Vector3(0, -0.006, -0.190), 0.056, 0.045 if chick else 0.084, func(_x: float, y: float, _p: Vector3) -> Color:
		return feathers.call(y * 0.9, 0.4) if chick else back.lerp(streak, 0.55 * smoothstep(0.2, 0.7, sin(y * 25.0))).lerp(band, 0.3 * smoothstep(0.4, 0.8, sin(y * 25.0 + PI))), 0.4, 6, 6)


## Half a ball looking along `out`, with a dark rim, the iris and a round pupil in crisp rings.
static func _eye(m: MeshKit, at: Vector3, out: Vector3, size: float, iris: Color, pupil: float) -> void:
	var side := Vector3.UP.cross(out).normalized()
	var up := out.cross(side)
	var rings := [0.0, pupil * 0.97, pupil * 1.03, 1.05, 1.12, 1.75]  # Angles from the middle.
	var paint := [Figure.DARK, Figure.DARK, iris.darkened(0.12), iris, Color("2b2226"), Color("2b2226")]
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
		"habit":  # It is a broken branch. It has always been a broken branch.
			a.open_wings(0.0)
			var k := smoothstep(0.2, 1.7, t)
			a.swell("body", Vector3(1.0 - 0.17 * k, 1.0 + 0.13 * k, 1.0 - 0.14 * k))
			a.tilt("body", Vector3(-0.06 * k, 0, 0.10 * k))
			a.tilt("head", Vector3(-0.72 * k, 0, 0))
			a.swell("eyes", Vector3(1.0, lerpf(1.0, 0.20, k), 1.0))
			a.tilt("tail", Vector3(-0.25 * k, 0, 0))
		"gentle":  # Opens one eye, thinks it over, and fluffs up.
			a.open_wings(0.0)
			var k := Animal.during(t, 0.0, 3.8, 0.5)
			var fluff := Animal.during(t, 1.7, 3.9, 0.6)
			var shake := fluff * sin(t * 34.0) * smoothstep(2.6, 2.0, t)
			a.swell("eye_l", Vector3(1.0, lerpf(1.0, 0.14, Animal.during(t, 0.0, 3.8, 0.35)), 1.0))
			a.swell("eye_r", Vector3(1.0, lerpf(1.0, 0.14, Animal.during(t, 0.0, 1.0, 0.35)), 1.0))
			a.swell("body", Vector3(1.0 + 0.16 * fluff, 1.0 - 0.03 * fluff, 1.0 + 0.16 * fluff))
			a.swell("head", Vector3.ONE * (1.0 - 0.06 * fluff))
			a.tilt("body", Vector3(0, 0.06 * shake, 0))
			a.watch("head", 0.55 * k)
			a.tilt("head", Vector3(-0.05 * k, 0.05 * shake, 0.16 * k))
		"fly":  # Lies along the air, without a sound.
			a.usual(what, t)
			a.tilt("body", Vector3(LEAN, 0, 0))
			a.tilt("head", Vector3(-LEAN * 0.85, 0, 0))
			a.tilt("tail", Vector3(-0.15, 0, 0))
			for part: String in ["wing_l", "wing_r"]:
				a.tilt(part, Vector3(-LEAN * 0.95, 0, 0))
		"sleep":  # Bill a little up, even now.
			a.open_wings(0.0)
			a.shut = true
			a.breathe("body", 0.022, 0.2)
			a.tilt("head", Vector3(-0.20, 0, 0.05))
		"rest":  # Slow and few movements. Mostly it only looks.
			a.open_wings(0.0)
			a.breathe("body", 0.016, 0.28)
			a.glance("head", 0.85, 3.4, 0.10)
			a.watch("head", 0.6 * a.ease_)
		_:
			a.usual(what, t)
