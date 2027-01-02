extends RefCounted
## Mudskippers: gobies that walk about on wet mud on their front fins. A blunt head with the eyes standing on top of it, a body
## that tapers away behind, and a back fin that goes up like a sail. `hull` is z, back, belly and half width from the tail to the
## snout, sitting on the ground. The hull is drawn as reef_fish.gd draws it.

const KINDS := [
	{"id": "blue", "name": "Blue-spotted", "main": "6f7258", "back": "565a48", "belly": "c4bfa2", "spot": "78bcd2", "fin": "56665a", "edge": "9ed0da", "arm": "7f7f62", "iris": "a59468", "high": 0.056, "wide": 0.94, "tip": 0.022},
	{"id": "barred", "name": "Barred", "main": "9a8872", "back": "655443", "belly": "e2dccd", "spot": "dfe2dc", "fin": "a06a5a", "edge": "efe4d2", "arm": "a08c74", "iris": "b59a78", "high": 0.046, "wide": 0.95, "tip": 0.0, "whole": 0.80},
	{"id": "golden", "name": "Golden-spotted", "main": "a59a8a", "back": "80776c", "belly": "e6dfd0", "spot": "e8922c", "fin": "b0543f", "edge": "f2ebdc", "arm": "a2978a", "iris": "c0a26c", "high": 0.040, "wide": 0.95, "tip": 0.026, "whole": 0.84},
	{"id": "giant", "name": "Giant", "main": "a0968a", "back": "83786c", "belly": "ebe6db", "spot": "eeebe2", "fin": "6c6a70", "edge": "f0ece2", "arm": "9f958a", "iris": "9c7f62", "high": 0.030, "wide": 1.16, "tip": 0.0, "whole": 1.35},
]
const HULL := [[-0.078, 0.0225, 0.0050, 0.0035], [-0.060, 0.0255, 0.0035, 0.0065], [-0.030, 0.0335, 0.0030, 0.0110], [0.000, 0.0410, 0.0035, 0.0150], [0.030, 0.0490, 0.0070, 0.0180], [0.055, 0.0560, 0.0120, 0.0205], [0.076, 0.0570, 0.0160, 0.0215], [0.092, 0.0500, 0.0190, 0.0190], [0.102, 0.0400, 0.0220, 0.0130]]
const ROWS := [-0.077, -0.066, -0.054, -0.042, -0.030, -0.018, -0.006, 0.006, 0.018, 0.030, 0.042, 0.054, 0.066, 0.076, 0.086, 0.094, 0.099, 0.1015]
const ABOUT := {"size": 0.22, "coat": "wet_skin", "speed": 0.15, "stride": 0.085, "gait": "crawl", "reach": 0.5}


# --- The shape of a body ------------------------------------------------------------------------------------------


## Back, belly and half width at z.
static func _at(hull: Array, z: float) -> Vector3:
	var n := hull.size()
	var i := 0
	while i < n - 2 and z > float(hull[i + 1][0]):
		i += 1
	var a: Array = hull[i]
	var b: Array = hull[i + 1]
	var wide: float = b[0] - a[0]
	var t := clampf((z - float(a[0])) / wide, 0.0, 1.0)
	var out := Vector3.ZERO
	for j in 3:
		var here: float = (b[j + 1] - a[j + 1]) / wide
		var before: float = (a[j + 1] - hull[i - 1][j + 1]) / (a[0] - hull[i - 1][0]) if i > 0 else here
		var after: float = (hull[i + 2][j + 1] - b[j + 1]) / (hull[i + 2][0] - b[0]) if i < n - 2 else here
		var into := (here + before) * 0.5
		var away := (here + after) * 0.5
		out[j] = lerpf(a[j + 1], b[j + 1], t * t * (3.0 - 2.0 * t)) + wide * t * (1.0 - t) * ((1.0 - t) * into - t * away)
	return out


## A place on the skin: `up` is -1 along the belly and 1 along the back, and `s` is which side.
static func _skin(hull: Array, z: float, up: float, s: float, proud := 0.0) -> Vector3:
	var r := _at(hull, z)
	return Vector3(s * (r.z * sqrt(maxf(1.0 - up * up, 0.0)) + proud), lerpf(r.y, r.x, up * 0.5 + 0.5) + up * proud, z)


static func _normal(hull: Array, z: float, up: float, s: float) -> Vector3:
	var r := _at(hull, z)
	var on := _at(hull, z + 0.002)
	var tall := (r.x - r.y) * 0.5
	var flat := Vector2(sqrt(maxf(1.0 - up * up, 0.0)) / maxf(r.z, 0.001), up / maxf(tall, 0.001)).normalized()
	var grow := Vector2((on.z - r.z) * sqrt(maxf(1.0 - up * up, 0.0)), lerpf(on.y - r.y, on.x - r.x, up * 0.5 + 0.5)) / 0.002
	return Vector3(s * flat.x, flat.y, -flat.dot(grow)).normalized()


## The whole body in one go. `lean` bends a ring forward or back by how high on the side it is. `paint` takes (band, z, up),
## where band counts how many colour stops there have been, from the tail.
static func _hull(m: MeshKit, hull: Array, rows: Array, nu: int, lean: Callable, paint: Callable) -> void:
	var band := 0
	var last := -1
	var start := m.points.size()
	for j in rows.size():
		var broke: bool = j > 0 and is_equal_approx(rows[j], rows[j - 1])
		if broke:
			band += 1
		var from := m.points.size()
		for i in nu + 1:
			var t := float(i) / nu * TAU
			var up := -cos(t)
			var s := 1.0 if t <= PI else -1.0
			var z: float = clampf(float(rows[j]) + float(lean.call(rows[j], up)), hull[0][0], hull[-1][0])
			m._point(_skin(hull, z, up, s), _normal(hull, z, up, s), paint.call(band, z, up), 0.0)
		if last >= 0 and not broke:
			for i in nu:
				_face(m, last + i, last + i + 1, from + i)
				_face(m, last + i + 1, from + i + 1, from + i)
		last = from
	for first: bool in [true, false]:  # Closed with a point at each end.
		var from := m.points.size()
		var ring := start if first else last
		var z: float = rows[0 if first else -1]
		var r := _at(hull, z)
		m._point(Vector3(0, (r.x + r.y) * 0.5, z + (-0.001 if first else 0.0012)), Vector3(0, 0, -1 if first else 1), paint.call(0 if first else band, z, 0.0), 0.0)
		for i in nu:
			_face(m, ring + i, ring + i + 1, from)


## A triangle that faces the way that its normals say.
static func _face(m: MeshKit, a: int, b: int, c: int) -> void:
	var cross := (m.points[c] - m.points[a]).cross(m.points[b] - m.points[a])
	if cross.length_squared() < 1e-16:
		return
	m.indices.append_array([a, b, c] if cross.dot(m.normals[a] + m.normals[b] + m.normals[c]) > 0.0 else [a, c, b])


## A mark laid on both sides. `where` takes (u, v) and gives z and up.
static func _mark(m: MeshKit, hull: Array, nu: int, nv: int, where: Callable, color: Variant, proud := 0.0007) -> void:
	for s: float in [-1.0, 1.0]:
		var from := m.points.size()
		for j in nv + 1:
			for i in nu + 1:
				var q: Vector2 = where.call(float(i) / nu, float(j) / nv)
				m._point(_skin(hull, q.x, q.y, s, proud), _normal(hull, q.x, q.y, s), color if color is Color else color.call(float(i) / nu, float(j) / nv), 0.0)
		for j in nv:
			for i in nu:
				var a := from + j * (nu + 1) + i
				_face(m, a, a + 1, a + nu + 1)
				_face(m, a + 1, a + nu + 2, a + nu + 1)


## A small round or lozenge mark on both sides.
static func _dot(m: MeshKit, hull: Array, z: float, up: float, long: float, tall: float, color: Color, sides := 4, proud := 0.0006) -> void:
	for s: float in [-1.0, 1.0]:
		var from := m.points.size()
		for i in sides:
			var t := i * TAU / sides
			var q := Vector2(z + cos(t) * long, up + sin(t) * tall)
			m._point(_skin(hull, q.x, q.y, s, proud), _normal(hull, q.x, q.y, s), color, 0.0)
		for i in range(1, sides - 1):
			_face(m, from, from + i, from + i + 1)


static func _along(list: Array, t: float) -> Vector3:
	var x := clampf(t, 0.0, 1.0) * (list.size() - 1)
	var i := mini(int(x), list.size() - 2)
	var a: Vector3 = list[i]
	var b: Vector3 = list[i + 1]
	return a.cubic_interpolate(b, list[i - 1] if i > 0 else a * 2.0 - b, list[i + 2] if i + 2 < list.size() else b * 2.0 - a, x - i)


## A fin with two sides, from its foot, which is inside the body, to its edge. `paint` takes (along, out).
static func _fin(m: MeshKit, foot: Array, edge: Array, nv: int, paint: Callable, thick := 0.0022, out := Vector3.RIGHT, steps := 2) -> void:
	m.surf(steps * 2, nv, func(u: float, v: float) -> Vector3:
		var h := 1.0 - absf(u * 2.0 - 1.0)
		var side := signf(0.5 - u) if absf(u - 0.5) > 0.01 else 0.0
		return _along(foot, v).lerp(_along(edge, v), h) + out * side * thick * (1.0 - 0.75 * h) * (0.25 + sin(PI * clampf(v, 0.0, 1.0))),
		func(u: float, v: float, _p: Vector3) -> Color: return paint.call(v, 1.0 - absf(u * 2.0 - 1.0)))


static func _v(y: float, z: float) -> Vector3:
	return Vector3(0, y, z)


# --- Each one -----------------------------------------------------------------------------------------------------


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var main := Color(k.main)
	var back := Color(k.back)
	var belly := Color(k.belly)
	var spot := Color(k.spot)
	var arm := Color(k.arm)
	var fin := Color(k.fin)
	var edge := Color(k.edge)
	var wide: float = k.wide
	var m := a.kit
	var hull := HULL.map(func(q: Array) -> Array: return [q[0], q[1], q[2], q[3] * wide])
	a.joint("body", Vector3(0, 0.012, 0.020))
	a.joint("head", Vector3(0, 0.026, 0.038), "body")
	a.bend("tail", [_v(0.020, -0.010), _v(0.015, -0.042), _v(0.013, -0.074), _v(0.013, -0.112)], "body")
	var behind: Callable = a._hang
	var body: int = a.names["body"]
	var head: int = a.names["head"]
	a._from_here(func(p: Vector3) -> PackedVector2Array:  # Soft at the neck and all down the tail.
		if p.z < 0.020:
			return behind.call(p)
		var f := smoothstep(0.022, 0.056, p.z)
		return PackedVector2Array([Vector2(body, 1.0 - f), Vector2(head, f)]))
	m.glow = lerpf(-2.0, Figure.FACE, 0.5)  # Between -1.5 and 0 it would shine blue at night.
	_hull(m, hull, ROWS, 14, func(_z: float, _up: float) -> float: return 0.0, func(_band: int, z: float, up: float) -> Color:
		var c := main.lerp(back, smoothstep(0.35, 0.95, up)).lerp(belly, smoothstep(-0.25, -0.72, up))
		match k.id:
			"barred":  # Dark saddles that run down and forward.
				var bar := sin((z - 0.012 * up) * 196.0 + 0.6)
				c = c.lerp(back.darkened(0.35), 0.85 * smoothstep(0.05, 0.75, bar) * smoothstep(-0.30, 0.15, up) * smoothstep(0.068, 0.045, z))
				c = c.lerp(back.darkened(0.25), 0.7 * smoothstep(0.05, 0.6, up) * smoothstep(0.05, 0.07, z))
			"golden":
				c = c.lerp(back, 0.30 * smoothstep(0.2, 0.8, sin(z * 150.0)) * smoothstep(0.0, 0.5, up))
			"blue":
				c = c.lerp(back.darkened(0.15), 0.6 * smoothstep(0.2, 0.9, sin(z * 135.0 + 1.0)) * smoothstep(-0.1, 0.4, up))
		return c)
	# Spots on the sides and cheeks.
	match k.id:
		"blue", "golden":
			for i in 13:
				for j in 4:
					var z := -0.064 + i * 0.0122 + 0.006 * (j % 2) + 0.003 * sin(i * 4.0 + j * 2.0)
					if z > 0.088 or (z > 0.050 and j == 0):
						continue
					_dot(m, hull, z, [0.72, 0.36, 0.0, -0.32][j] + 0.08 * sin(i * 7.0 + j), 0.0016 + 0.0004 * sin(i * 3.0 + j), 0.055 if z > 0.0 else 0.09, spot, 5)
		"barred":  # Thin silver lines, standing up from the belly.
			for i in 12:
				var z := -0.050 + i * 0.0092
				_mark(m, hull, 1, 3, func(u: float, v: float) -> Vector2: return Vector2(z + (u - 0.5) * 0.0022 * (1.0 - 0.6 * v) + 0.002 * v, lerpf(-0.75, 0.02, v)), spot, 0.0006)
		"giant":  # One dark stripe from the eye to the tail, and white spots below it.
			_mark(m, hull, 1, 14, func(u: float, v: float) -> Vector2: return Vector2(lerpf(-0.068, 0.076, v), 0.44 + (u - 0.5) * (0.30 - 0.06 * sin(v * 26.0)) * sqrt(sin(PI * clampf(v, 0.03, 0.94)))), Color("3a302c"), 0.0005)
			for q: Vector2 in [Vector2(0.087, -0.10), Vector2(0.079, 0.06), Vector2(0.078, -0.28), Vector2(0.070, -0.10), Vector2(0.063, -0.34), Vector2(0.060, 0.08), Vector2(0.052, -0.14), Vector2(0.036, 0.00), Vector2(0.022, -0.16), Vector2(0.006, 0.02), Vector2(-0.012, -0.14), Vector2(-0.030, 0.02)]:
				_dot(m, hull, q.x, q.y, 0.0017, 0.065, spot, 5)
	# The low second fin, and one to match beneath.
	var low := func(v: float, h: float) -> Color:
		var c := main.lerp(fin, smoothstep(0.0, 0.35, h))
		match k.id:
			"blue": return c.lerp(edge, 0.8 * smoothstep(0.35, 0.8, sin(v * 50.0)) * smoothstep(0.1, 0.3, h))
			"giant": return c.lerp(edge, smoothstep(0.72, 0.95, h))
		return c.lerp(Color("2f2830"), 0.85 * smoothstep(0.28, 0.12, absf(h - 0.62))).lerp(edge, smoothstep(0.88, 1.0, h))
	_fin(m, [_v(0.034, -0.002), _v(0.030, -0.028), _v(0.021, -0.064)], [_v(0.044, -0.005), _v(0.052, -0.020), _v(0.049, -0.045), _v(0.040, -0.074), _v(0.026, -0.074)], 12 if k.id == "blue" else 7, low, 0.0016, Vector3.RIGHT, 3)
	# Tail: rounded, and longer above than below, held just off the mud.
	_fin(m, [_v(0.022, -0.070), _v(0.013, -0.073), _v(0.006, -0.070)], [_v(0.030, -0.082), _v(0.034, -0.103), _v(0.019, -0.117), _v(0.005, -0.106), _v(0.0025, -0.082)], 9, func(v: float, h: float) -> Color:
		var c := main.lerp(fin, 0.55 * h)
		return c.lerp(edge if k.id == "blue" else back.darkened(0.3), 0.7 * smoothstep(0.4, 0.85, sin(h * 15.0 + 0.4)) * smoothstep(0.1, 0.4, h)), 0.0026, Vector3.RIGHT, 3)
	m.glow = 0.0
	# The sail.
	a.joint("sail", _v(0.043, 0.010), "body")
	var high: float = k.high
	var tip: float = k.tip
	var foot := [_v(0.040, 0.034), _v(0.036, 0.016), _v(0.030, -0.002)]
	var top := [_v(0.062, 0.035), _v(0.049 + high + tip, 0.018 if tip > 0.0 else 0.027), _v(0.048 + high * 0.86, 0.008), _v(0.044 + high * 0.68, -0.006), _v(0.040 + high * 0.40, -0.014), _v(0.036, -0.012)]
	if k.id == "blue":  # Long threads at the ends of the spines.
		top = [_v(0.064, 0.038), _v(0.049 + high + tip * 0.6, 0.030), _v(0.047 + high + tip, 0.012), _v(0.045 + high * 0.92, -0.006), _v(0.040 + high * 0.55, -0.019), _v(0.036, -0.016)]
	_fin(m, foot, top, 14 if k.id == "blue" else 10, func(v: float, h: float) -> Color:
		var c := fin.darkened(0.12 * (0.5 + 0.5 * sin(v * 40.0)))
		match k.id:
			"blue": return c.lerp(edge, 0.85 * smoothstep(0.2, 0.7, sin(v * 44.0 + h * 9.0)) * smoothstep(0.15, 0.35, h))
			"giant": return c.lerp(edge, smoothstep(0.72, 0.95, h))
		return c.lerp(Color("2a242c"), 0.95 * smoothstep(0.26, 0.12, absf(h - 0.72))).lerp(edge, smoothstep(0.88, 1.0, h)), 0.0018, Vector3.RIGHT, 4)
	# Arms: a stout stalk out from the shoulder to an elbow, and a fan that lies on the mud.
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var flip := Vector3(s, 1, 1)
		a.joint("arm_" + side, Vector3(0.015 * wide * s, 0.023, 0.042), "body")
		a.loft([Vector3(0.012 * wide, 0.024, 0.044) * flip, Vector3(0.024 * wide, 0.022, 0.036) * flip, Vector3(0.034 * wide, 0.014, 0.036) * flip], [Vector2(0.0080, 0.0085), Vector2(0.0070, 0.0068), Vector2(0.0070, 0.0050)], arm, 8, 5, Vector3(0, 0, 1))
		a.joint("hand_" + side, Vector3(0.033 * wide, 0.014, 0.036) * flip, "arm_" + side)
		var lines := func(v: float, h: float) -> Color: return arm.lerp(belly, 0.45 * h).lerp(back, 0.5 * smoothstep(0.0, 0.8, sin(v * 31.0)) * smoothstep(0.15, 0.5, h))
		_fin(m, [Vector3(0.031 * wide, 0.0160, 0.0300) * flip, Vector3(0.036 * wide, 0.0145, 0.036) * flip, Vector3(0.031 * wide, 0.0130, 0.0425) * flip],
				[Vector3(0.040 * wide, 0.0035, 0.020) * flip, Vector3(0.052 * wide, 0.0020, 0.026) * flip, Vector3(0.057 * wide, 0.0018, 0.041) * flip, Vector3(0.050 * wide, 0.0018, 0.056) * flip, Vector3(0.037 * wide, 0.0030, 0.058) * flip], 9, lines, 0.0022, Vector3(0.45 * s, 0.9, 0), 2)
	# The small hip fins that it props itself on.
	a.on("body")
	for s: float in [-1.0, 1.0]:
		_fin(m, [Vector3(s * 0.006, 0.014, 0.052), Vector3(s * 0.009, 0.013, 0.036)], [Vector3(s * 0.010, 0.0025, 0.060), Vector3(s * 0.018, 0.0015, 0.050), Vector3(s * 0.017, 0.0020, 0.034)], 4, func(_v2: float, _h: float) -> Color: return belly.lerp(main, 0.25), 0.0030)
	# Mouth: long and level, low on the face, with a thick upper lip.
	a.on("head")
	m.glow = Figure.FACE
	var lip := []
	for q: Array in [[0.080, -0.34], [0.091, -0.31], [0.0985, -0.27]]:
		lip.append(_skin(hull, q[0], q[1], 1.0, 0.0002))
	var smile := [lip[0], lip[1], lip[2], Vector3(0, 0.0275, 0.1045), lip[2] * Vector3(-1, 1, 1), lip[1] * Vector3(-1, 1, 1), lip[0] * Vector3(-1, 1, 1)]
	m.tube(smile, [0.0007, 0.0013, 0.0015, 0.0015, 0.0015, 0.0013, 0.0007], back.darkened(0.55), 5, 12)
	for s: float in [-1.0, 1.0]:  # Two short nose tubes hang over it.
		m.tube([Vector3(s * 0.0065, 0.0405, 0.1000), Vector3(s * 0.0075, 0.0345, 0.1040)], [0.0017, 0.0010], back, 5, 1)
	# The eyes, side by side on top like two beads. Each can be drawn down into its socket.
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.0096, 0.0545, 0.0750), Vector3(0.0104, 0.0086, 0.0110), main.lerp(back, 0.75), 10, 5)
	a.joint("eyes", _v(0.0545, 0.0755), "head")
	for s: float in [-1.0, 1.0]:
		var p := Vector3(s * 0.0100, 0.0606, 0.0760)
		a.joint("eye_l" if s < 0.0 else "eye_r", p - _v(0.0085, 0), "eyes")
		m.xf = Transform3D(Basis.looking_at(-Vector3(0.80 * s, 0.16, 0.58).normalized()), p)
		var size := 0.0088
		m.ball(Vector3.ZERO, size, Color(k.iris), 14, 8)
		m.ball(Vector3(0, 0, size * 0.60), Vector3(0.66, 0.56, 0.52) * size, Figure.DARK, 12, 6)
		m.ball(Vector3(-0.18 * s, 0.30, 1.02) * size, size * 0.17, Figure.GLINT, 5, 3)
		m.xf = Transform3D.IDENTITY
	m.glow = 0.0


# --- How it moves -------------------------------------------------------------------------------------------------


## 0 is folded along the back and 1 is right up.
static func _sail(a: Animal, k: float) -> void:
	a.swell("sail", Vector3(1.0, lerpf(0.20, 1.0, k), 1.0))
	a.tilt("sail", Vector3(-0.22 * (1.0 - k), 0, 0))


## Draws one eye down into the head, as they do, and lets it up again.
static func _wink(a: Animal, which: String, k: float) -> void:
	a.swell(which, Vector3(1.0 - 0.1 * k, 1.0 - 0.86 * k, 1.0 - 0.1 * k))


static func _arms(a: Animal, by: Vector3, hand := 0.0) -> void:
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		a.tilt("arm_" + side, Vector3(by.x, by.y * s, by.z * s))
		a.tilt("hand_" + side, Vector3(0, 0, hand * s))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("whole", 1.0)))
	match what:
		"go", "run":  # Rows itself along: both arms forward, then both back, with the tail dragging a line in the mud.
			var stride := a.way / (float(ABOUT.stride) * (1.0 if what == "go" else 1.5))
			var n := floorf(stride)
			var k := stride - n
			var skip := fposmod(n, 6.0) >= 5.0 or what == "run"  # Now and then a flip of the tail instead.
			if skip:
				var up := Animal.arc(clampf((k - 0.22) / 0.68, 0.0, 1.0))
				var coil := Animal.during(k, 0.0, 0.34, 0.14)
				a.slide("all", Vector3(0, 0.050 * up, 0.012 * up))
				a.tilt("all", Vector3(-0.30 * up + 0.05 * coil, 0, 0))
				a.curl("tail", Vector3(0, (1.5 * coil - 0.7 * up) * (1.0 if fposmod(n, 12.0) < 6.0 else -1.0), 0))
				_arms(a, Vector3(0, 0.9 * up, 0.35 * up))
				_sail(a, 0.7 * up)
			else:
				var pull := smoothstep(0.0, 0.5, k)  # On its arms, going over them.
				var reach := smoothstep(0.5, 0.95, k)
				var on := Animal.arc(clampf(k / 0.55, 0.0, 1.0))
				var swing := Animal.arc(clampf((k - 0.5) / 0.5, 0.0, 1.0))
				a.slide("all", Vector3(0, 0, 0.018 * (pull - k)))
				a.slide("body", Vector3(0, 0.0065 * on, 0))
				a.tilt("body", Vector3(-0.13 * on, 0, 0))
				a.tilt("head", Vector3(0.07 * on - 0.05 * swing, 0, 0))
				_arms(a, Vector3(0, lerpf(-0.50, 0.60, pull) - 1.10 * reach, 0.30 * swing - 0.12 * on), -0.20 * on)
				a.curl("tail", Vector3(0.14 * on, 0.22 * sin(stride * PI), 0))
				_sail(a, 0.12 + 0.10 * swing)
		"habit":  # Up goes the sail. It gathers itself, and jumps straight up, and comes down where it was.
			var n := floorf(t / 3.4)
			var k := t - n * 3.4
			var coil := Animal.during(k, 0.75, 1.32, 0.26)
			var fly := clampf((k - 1.22) / 0.72, 0.0, 1.0)
			var up := Animal.arc(fly)
			_sail(a, Animal.during(k, 0.05, 2.7, 0.35) * (0.90 + 0.10 * sin(k * 20.0)))
			a.slide("all", Vector3(0, 0.23 * up, 0))
			a.tilt("all", Vector3(-1.15 * sin(PI * pow(fly, 0.8)), 0, 0))
			a.slide("body", Vector3(0, -0.003 * coil, 0))
			a.tilt("head", Vector3(-0.12 * coil, 0, 0))
			a.curl("tail", Vector3(0.12 * up, 1.35 * coil * (1.0 - fly) - 0.55 * sin(fly * TAU * 1.5) * up, 0))
			_arms(a, Vector3(0, 0.75 * up - 0.30 * coil, 0.40 * up))
			var land := Animal.during(k, 1.94, 2.25, 0.12)
			a.tilt("body", Vector3(0.07 * land, 0, 0))
			_wink(a, "eyes", land)
			if k > 2.3:
				a.glance("head", 0.18, 0.7, 0.05)
		"gentle":  # Up to the very edge, sail up and down, and then it blinks, one eye at a time.
			var k := Animal.during(t, 0.0, 3.6, 0.6)
			a.slide("all", Vector3(0, 0, 0.030 * k))
			a.slide("body", Vector3(0, 0.004 * k, 0))
			a.tilt("body", Vector3(-0.12 * k, 0, 0))
			a.watch("head", 0.28 * k, 0.5)
			_arms(a, Vector3(0, 0.25 * sin(minf(t, 1.0) * TAU) * (1.0 - smoothstep(0.8, 1.0, t)), -0.08 * k))
			_sail(a, 0.10 + 0.90 * maxf(Animal.during(t, 0.45, 1.25, 0.25), Animal.during(t, 1.45, 3.3, 0.3)))
			_wink(a, "eye_l", Animal.during(t, 1.55, 2.05, 0.17))
			_wink(a, "eye_r", Animal.during(t, 2.30, 2.80, 0.17))
		"sleep":  # Flat on the mud with its eyes drawn in.
			a.shut = true
			a.breathe("body", 0.02, 0.2)
			_sail(a, 0.0)
			a.slide("body", Vector3(0, -0.0015, 0))
			a.tilt("head", Vector3(0.10, 0, 0))
			_arms(a, Vector3(0, 0.45, 0.05))
			a.curl("tail", Vector3(0, 0.55, 0))
		"wary":
			_sail(a, 0.55)
			a.tilt("body", Vector3(-0.12, 0, 0))
			a.watch("head", 0.5, 0.5)
		_:
			a.breathe("body", 0.012, 0.6)
			a.glance("head", 0.22, 2.3, 0.07)
			a.watch("head", 0.25 * a.ease_, 0.5)
			_sail(a, 0.15 + 0.45 * smoothstep(0.45, 0.9, a.chance(floorf(a.clock * 0.5))) * sin(PI * fposmod(a.clock * 0.5, 1.0)))
			a.curl("tail", Vector3(0, 0.30 * a.chance(floorf(a.clock * 0.22)), 0))
			# Often one eye goes down by itself.
			var beat := a.clock / 1.7
			var one := a.chance(floorf(beat))
			if absf(one) > 0.45:
				_wink(a, "eye_l" if one < 0.0 else "eye_r", Animal.during(fposmod(beat, 1.0) * 1.7, 0.2, 0.55, 0.13))
