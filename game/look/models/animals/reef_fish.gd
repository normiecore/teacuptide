extends RefCounted
## Small fish of the reef, held upright and narrow, so that each is plainest from the side. All are drawn by the same few
## functions from their own numbers: `hull` is z, back, belly and half width from the tail to the snout, and `rows` is where
## its rings are, with a z given twice where one colour stops dead and another begins.

const KINDS := [
	{"id": "clown", "big": 0.68, "name": "Clown anemonefish", "main": "dd7a34", "low": "e58c48", "iris": "e0a870", "eye": Vector3(0.0165, 0.012, 0.0660), "size": 0.0072, "lip": "d9803f", "lips": Vector3(0, -0.0035, 0.0985),
		"hull": [[-0.075, 0.014, -0.014, 0.005], [-0.055, 0.020, -0.020, 0.010], [-0.020, 0.037, -0.037, 0.019], [0.020, 0.044, -0.042, 0.024], [0.055, 0.036, -0.034, 0.023], [0.080, 0.0255, -0.0255, 0.0185], [0.093, 0.0145, -0.0175, 0.0135], [0.100, 0.003, -0.009, 0.006]],
		"rows": [-0.072, -0.063, -0.063, -0.060, -0.060, -0.050, -0.050, -0.047, -0.047, -0.022, -0.004, -0.004, 0.000, 0.000, 0.017, 0.017, 0.021, 0.021, 0.035, 0.035, 0.039, 0.039, 0.053, 0.053, 0.057, 0.057, 0.076, 0.090, 0.097, 0.100]},
	{"id": "tang", "big": 0.98, "name": "Blue tang", "main": "3560b4", "low": "4a77c4", "iris": "86a2cc", "eye": Vector3(0.0125, 0.020, 0.0720), "size": 0.0062, "lip": "3b5fa6", "lips": Vector3(0, -0.0020, 0.1010),
		"hull": [[-0.075, 0.010, -0.010, 0.0035], [-0.058, 0.014, -0.014, 0.0055], [-0.030, 0.039, -0.039, 0.0125], [0.010, 0.051, -0.050, 0.0175], [0.045, 0.048, -0.045, 0.0185], [0.075, 0.034, -0.030, 0.0150], [0.094, 0.014, -0.013, 0.0085], [0.102, 0.003, -0.007, 0.003]],
		"rows": [-0.074, -0.062, -0.048, -0.030, -0.012, 0.010, 0.032, 0.054, 0.072, 0.086, 0.096, 0.1005]},
	{"id": "idol", "big": 0.88, "name": "Moorish idol", "main": "f0e8d2", "low": "f0e8d2", "iris": "8a6a50", "eye": Vector3(0.0118, 0.016, 0.0560), "size": 0.0058, "lip": "3a3034", "lips": Vector3(0, -0.0075, 0.1075),
		"hull": [[-0.062, 0.009, -0.009, 0.0035], [-0.048, 0.013, -0.013, 0.0055], [-0.025, 0.040, -0.040, 0.0110], [0.005, 0.054, -0.053, 0.0150], [0.035, 0.047, -0.045, 0.0165], [0.060, 0.029, -0.027, 0.0130], [0.078, 0.011, -0.017, 0.0080], [0.096, 0.000, -0.014, 0.0055], [0.108, -0.004, -0.012, 0.003]],
		"rows": [-0.061, -0.053, -0.053, -0.044, -0.032, -0.021, -0.021, -0.010, 0.006, 0.023, 0.023, 0.036, 0.050, 0.062, 0.062, 0.074, 0.084, 0.098, 0.098, 0.107]},
	{"id": "angel", "big": 0.96, "name": "Yellowtail angelfish", "main": "2a2732", "low": "2f2c38", "iris": "a89468", "eye": Vector3(0.0150, 0.014, 0.0690), "size": 0.0066, "lip": "dfc04a", "lips": Vector3(0, -0.0085, 0.1000),
		"hull": [[-0.075, 0.015, -0.015, 0.0045], [-0.058, 0.021, -0.021, 0.0070], [-0.025, 0.043, -0.042, 0.0140], [0.012, 0.050, -0.050, 0.0190], [0.045, 0.045, -0.046, 0.0205], [0.072, 0.0315, -0.034, 0.0175], [0.091, 0.0115, -0.022, 0.0120], [0.101, -0.003, -0.014, 0.005]],
		"rows": [-0.074, -0.058, -0.058, -0.034, -0.010, 0.014, 0.036, 0.036, 0.049, 0.049, 0.066, 0.082, 0.094, 0.100]},
	{"id": "lined", "big": 1.05, "name": "Lined butterflyfish", "main": "f1eadb", "low": "f3eee2", "iris": "80695c", "eye": Vector3(0.0118, 0.009, 0.0670), "size": 0.0060, "lip": "57484a", "lips": Vector3(0, -0.0085, 0.1070),
		"hull": [[-0.070, 0.011, -0.011, 0.0040], [-0.056, 0.016, -0.016, 0.0060], [-0.030, 0.046, -0.043, 0.0120], [0.005, 0.061, -0.054, 0.0165], [0.035, 0.054, -0.047, 0.0170], [0.062, 0.030, -0.030, 0.0130], [0.080, 0.009, -0.020, 0.0085], [0.097, -0.002, -0.014, 0.0050], [0.108, -0.006, -0.011, 0.003]],
		"rows": [-0.069, -0.056, -0.056, -0.036, -0.014, 0.010, 0.032, 0.052, 0.059, 0.059, 0.074, 0.074, 0.092, 0.107]},
	{"id": "parrot", "big": 1.15, "name": "Parrotfish", "main": "3f9c98", "low": "7cc0b2", "iris": "d99a62", "eye": Vector3(0.0168, 0.013, 0.0690), "size": 0.0060, "lip": "dfe3cf", "lips": Vector3(0, -0.0045, 0.1010),
		"hull": [[-0.070, 0.0125, -0.0125, 0.0055], [-0.052, 0.015, -0.015, 0.0085], [-0.020, 0.029, -0.030, 0.0165], [0.018, 0.037, -0.037, 0.0220], [0.050, 0.036, -0.034, 0.0225], [0.076, 0.0285, -0.0265, 0.0190], [0.092, 0.0160, -0.0180, 0.0140], [0.101, 0.004, -0.010, 0.0065]],
		"rows": [-0.069, -0.056, -0.036, -0.014, 0.010, 0.032, 0.046, 0.060, 0.074, 0.086, 0.095, 0.101]},
]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.38, "gait": "swim", "wave": 0.17, "beat": 1.7, "swims": true, "reach": 0.4}
const BLACK := Color("28242d")
const WHITE := Color("f3ede0")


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
		m._point(Vector3(0, (r.x + r.y) * 0.5, z + (-0.001 if first else 0.0015)), Vector3(0, 0, -1 if first else 1), paint.call(0 if first else band, z, 0.0), 0.0)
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
static func _dot(m: MeshKit, hull: Array, z: float, up: float, long: float, tall: float, color: Color, sides := 4, proud := 0.0007) -> void:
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
	var hull: Array = k.hull
	var main := Color(k.main)
	var low := Color(k.low)
	var m := a.kit
	a.joint("body", Vector3(0, 0, 0.03))
	a.bend("spine", [_v(0, 0.012), _v(0, -0.022), _v(0, -0.052), _v(0, -0.110)], "body")
	var behind: Callable = a._hang  # The head keeps still upon the body, so that eyes, lips and marks stay on it.
	var body: int = a.names["body"]
	var first: int = a.names["spine_1"]
	a._from_here(func(p: Vector3) -> PackedVector2Array:
		if p.z <= 0.012:
			return behind.call(p)
		var f := smoothstep(0.012, 0.040, p.z)
		return PackedVector2Array([Vector2(body, 0.5 + 0.5 * f), Vector2(first, 0.5 - 0.5 * f)]))
	var yellow := Color("e2bd45")
	var straight := func(_z: float, _up: float) -> float: return 0.0
	match k.id:
		"clown":  # Three white bands, each with a black line down both edges. The middle one bulges forward.
			var fin := func(v: float, h: float) -> Color: return main.lerp(BLACK, smoothstep(0.62, 0.95, h) * smoothstep(-0.1, 0.1, v))
			_hull(m, hull, k.rows, 12, func(z: float, up: float) -> float:
				return 0.013 * maxf(0.0, 1.0 - up * up * 1.6) * smoothstep(-0.02, 0.002, z) * smoothstep(0.032, 0.012, z) - 0.006 * up * up * smoothstep(0.030, 0.037, z) * smoothstep(0.075, 0.057, z),
				func(band: int, _z: float, up: float) -> Color:
					return ([main, BLACK, WHITE, BLACK, main, BLACK, WHITE, BLACK, main, BLACK, WHITE, BLACK, main][band] as Color).lerp(low if band in [0, 4, 8, 12] else WHITE, 0.4 * smoothstep(0.0, -0.9, up) if band in [0, 4, 8, 12] else 0.0))
			_fin(m, [_v(0.034, 0.045), _v(0.038, 0.020), _v(0.030, -0.012), _v(0.016, -0.050)], [_v(0.044, 0.038), _v(0.058, 0.018), _v(0.049, -0.006), _v(0.054, -0.036), _v(0.026, -0.060)], 8, fin)
			_fin(m, [_v(-0.036, -0.004), _v(-0.022, -0.030), _v(-0.014, -0.050)], [_v(-0.045, -0.006), _v(-0.056, -0.034), _v(-0.026, -0.060)], 5, fin)
			_fin(m, [_v(0.013, -0.066), _v(0.0, -0.069), _v(-0.013, -0.066)], [_v(0.025, -0.080), _v(0.023, -0.106), _v(0.0, -0.112), _v(-0.023, -0.106), _v(-0.025, -0.080)], 6, fin, 0.003)
			_pelvics(a, _v(-0.036, 0.030), _v(-0.060, 0.004), 0.010, main, BLACK)
			_pectorals(a, Vector3(0.0225, -0.006, 0.030), Vector3(0.044, -0.010, 0.000), 0.018, main, BLACK)
		"tang":
			_hull(m, hull, k.rows, 12, straight, func(_band: int, z: float, up: float) -> Color:
				var c := main.lerp(low, 0.5 * smoothstep(0.0, -0.8, up)).lerp(BLACK, smoothstep(0.75, 0.8, up) * smoothstep(-0.052, -0.040, z) * smoothstep(0.080, 0.066, z))
				return c.lerp(yellow, smoothstep(-0.058, -0.066, z)))
			# The painter's palette: black from the eye along the back to the tail, and hooked back round a blue oval.
			_mark(m, hull, 11, 3, func(u: float, v: float) -> Vector2:
				var z := lerpf(-0.066, 0.079, u)
				var under := _along([_v(0.05, 0), _v(-0.35, 0), _v(-0.52, 0), _v(-0.46, 0), _v(-0.38, 0), _v(-0.08, 0), _v(0.24, 0), _v(0.22, 0)], u).y
				return Vector2(z, lerpf(under, 0.91 * smoothstep(1.0, 0.90, u) + 0.40 * smoothstep(0.90, 1.0, u), v)), BLACK)
			for s: float in [1.0]:
				_dot(m, hull, 0.0, 0.10, 0.029, 0.27, main, 10, 0.0017)
			_mark(m, hull, 1, 1, func(u: float, v: float) -> Vector2: return Vector2(lerpf(-0.071, -0.040, u), (0.75 - 0.72 * u) * (v * 2.0 - 1.0)), yellow, 0.0016)
			var fin := func(_v2: float, h: float) -> Color: return main.lerp(BLACK, smoothstep(0.55, 0.9, h))
			_fin(m, [_v(0.040, 0.062), _v(0.046, 0.020), _v(0.034, -0.030), _v(0.012, -0.056)], [_v(0.044, 0.062), _v(0.066, 0.025), _v(0.058, -0.034), _v(0.022, -0.064)], 7, fin)
			_fin(m, [_v(-0.046, 0.026), _v(-0.034, -0.026), _v(-0.012, -0.056)], [_v(-0.050, 0.026), _v(-0.060, -0.028), _v(-0.022, -0.064)], 5, fin)
			_fin(m, [_v(0.009, -0.064), _v(0.0, -0.067), _v(-0.009, -0.064)], [_v(0.036, -0.108), _v(0.017, -0.100), _v(0.0, -0.097), _v(-0.017, -0.100), _v(-0.036, -0.108)], 6, func(v: float, h: float) -> Color: return yellow.lerp(BLACK, smoothstep(0.30, 0.49, absf(v - 0.5))), 0.0025, Vector3.RIGHT, 1)
			_pelvics(a, _v(-0.043, 0.044), _v(-0.064, 0.024), 0.006, main, BLACK)
			_pectorals(a, Vector3(0.0175, -0.010, 0.046), Vector3(0.040, -0.008, 0.014), 0.013, main, yellow)
		"idol":
			var gold := Color("e2bf56")
			_hull(m, hull, k.rows, 12, func(z: float, up: float) -> float: return -0.010 * up * smoothstep(0.045, 0.062, z) * smoothstep(0.085, 0.064, z) - 0.008 * up * up * smoothstep(-0.045, -0.02, z) * smoothstep(0.045, 0.02, z), func(band: int, z: float, _up: float) -> Color:
				return ([WHITE, BLACK, main.lerp(gold, 0.85 * smoothstep(0.016, -0.018, z)), BLACK, main, BLACK][band] as Color))
			# The saddle over the snout, edged in black.
			m.surf(4, 4, func(u: float, v: float) -> Vector3: return _skin(hull, lerpf(0.074, 0.091, v), cos(absf(u * 2.0 - 1.0) * 1.62), 1.0 if u >= 0.5 else -1.0, 0.0013), func(u: float, v: float, _p: Vector3) -> Color: return Color("e0a040").lerp(BLACK, 0.85 * smoothstep(0.4, 1.0, absf(v * 2.0 - 1.0))), false, false)
			var fin := func(v: float, h: float) -> Color: return BLACK.lerp(main, smoothstep(0.04, 0.10, v)).lerp(gold, 0.7 * smoothstep(0.35, 0.55, v)).lerp(BLACK, smoothstep(0.58, 0.66, v)).lerp(WHITE, 0.8 * smoothstep(0.93, 1.0, v) * h)
			_fin(m, [_v(0.036, 0.044), _v(0.046, 0.015), _v(0.034, -0.022), _v(0.010, -0.050)], [_v(0.042, 0.040), _v(0.095, 0.000), _v(0.075, -0.036), _v(0.018, -0.056)], 7, fin)
			_fin(m, [_v(-0.046, 0.012), _v(-0.036, -0.018), _v(-0.010, -0.050)], [_v(-0.050, 0.010), _v(-0.088, -0.034), _v(-0.018, -0.056)], 7, func(v: float, h: float) -> Color: return main.lerp(gold, 0.7 * smoothstep(0.1, 0.35, v)).lerp(BLACK, smoothstep(0.38, 0.48, v)).lerp(WHITE, 0.8 * smoothstep(0.9, 1.0, v) * h))
			_fin(m, [_v(0.008, -0.054), _v(0.0, -0.056), _v(-0.008, -0.054)], [_v(0.032, -0.090), _v(0.014, -0.084), _v(0.0, -0.082), _v(-0.014, -0.084), _v(-0.032, -0.090)], 5, func(_v2: float, h: float) -> Color: return BLACK.lerp(WHITE, smoothstep(0.75, 1.0, h)), 0.0022)
			_pelvics(a, _v(-0.038, 0.040), _v(-0.074, 0.010), 0.006, BLACK, BLACK)
			_pectorals(a, Vector3(0.0165, -0.006, 0.036), Vector3(0.036, -0.004, 0.010), 0.011, BLACK, BLACK)
			# The streamer, as long again as the fish.
			var path := [_v(0.062, 0.002), _v(0.098, -0.008), _v(0.120, -0.040), _v(0.127, -0.078), _v(0.122, -0.118)]
			a.bend("trail", [path[0], path[2], path[4]], "body")
			m.surf(4, 6, func(u: float, v: float) -> Vector3:
				var broad := lerpf(0.0085, 0.0010, sqrt(v))
				return _along(path, v) + Vector3(cos(u * TAU) * 0.0012, sin(u * TAU) * broad, sin(u * TAU) * broad * (1.0 - v)), WHITE, true)
			a.on("body")
		"angel":
			var face := Color("5f7fa6")
			_hull(m, hull, k.rows, 12, func(z: float, up: float) -> float: return -0.012 * up * smoothstep(0.02, 0.036, z) * smoothstep(0.075, 0.055, z), func(band: int, z: float, up: float) -> Color:
				match band:
					0: return yellow
					1: return main.lerp(Color("3d4a72"), 0.5 * smoothstep(0.2, -0.9, up))
					2: return Color("e9e4d2")
				return face.lerp(Color("7f9cba"), smoothstep(0.0, -0.8, up)).lerp(yellow, smoothstep(0.091, 0.097, z)))
			for q: Vector2 in [Vector2(0.056, 0.52), Vector2(0.055, -0.05), Vector2(0.055, -0.42), Vector2(0.059, -0.70), Vector2(0.063, -0.24), Vector2(0.0645, 0.78), Vector2(0.071, -0.50), Vector2(0.079, -0.18), Vector2(0.082, 0.45), Vector2(0.0665, -0.02)]:
				_dot(m, hull, q.x, q.y, 0.0025, 0.066, yellow, 6)
			var fin := func(_v2: float, h: float) -> Color: return main.lerp(Color("4c74b8"), smoothstep(0.70, 1.0, h))
			_fin(m, [_v(0.040, 0.050), _v(0.044, 0.010), _v(0.034, -0.030), _v(0.016, -0.060)], [_v(0.044, 0.048), _v(0.060, 0.010), _v(0.060, -0.036), _v(0.048, -0.062), _v(0.020, -0.066)], 8, fin)
			_fin(m, [_v(-0.044, 0.018), _v(-0.036, -0.026), _v(-0.016, -0.060)], [_v(-0.050, 0.018), _v(-0.061, -0.034), _v(-0.050, -0.060), _v(-0.020, -0.066)], 6, fin)
			_fin(m, [_v(0.014, -0.066), _v(0.0, -0.069), _v(-0.014, -0.066)], [_v(0.026, -0.088), _v(0.022, -0.106), _v(0.0, -0.110), _v(-0.022, -0.106), _v(-0.026, -0.088)], 6, func(_v2: float, _h: float) -> Color: return yellow, 0.003, Vector3.RIGHT, 1)
			_pelvics(a, _v(-0.042, 0.036), _v(-0.070, 0.010), 0.008, main, main)
			_pectorals(a, Vector3(0.0205, -0.012, 0.034), Vector3(0.042, -0.012, 0.004), 0.014, main, yellow)
		"lined":
			_hull(m, hull, k.rows, 12, func(z: float, up: float) -> float: return -0.008 * up * smoothstep(0.045, 0.059, z) * smoothstep(0.092, 0.074, z), func(band: int, _z: float, _up: float) -> Color:
				return [yellow, main, BLACK, main][band])
			for i in 8:  # Fine upright lines, a little bowed.
				var z := -0.034 + i * 0.0100
				_mark(m, hull, 1, 4, func(u: float, v: float) -> Vector2:
					var up := sin(lerpf(-PI / 3.0, PI / 3.0, v))  # On the hull's own points, so that it never dips under.
					return Vector2(z + (u - 0.5) * 0.0025 - 0.007 * up * up + 0.003, up), Color("3d3840"), 0.0010)
			# A black crescent under the back fin, down to the root of the tail.
			_mark(m, hull, 6, 3, func(u: float, v: float) -> Vector2: return Vector2(lerpf(-0.0575, 0.012, u), lerpf(0.99 - 0.52 * pow(1.0 - u, 0.6), 0.995, 1.0 - (1.0 - v) * (1.0 - v))), BLACK, 0.0014)
			_dot(m, hull, 0.0600, 0.76, 0.0050, 0.13, WHITE, 5, 0.0014)
			var fin := func(_v2: float, h: float) -> Color: return main.lerp(yellow, smoothstep(0.15, 0.4, h)).lerp(BLACK, 0.6 * smoothstep(0.93, 1.0, h))
			_fin(m, [_v(0.050, 0.036), _v(0.056, 0.004), _v(0.040, -0.030), _v(0.012, -0.056)], [_v(0.054, 0.036), _v(0.073, 0.002), _v(0.066, -0.038), _v(0.040, -0.062), _v(0.015, -0.060)], 8, fin)
			_fin(m, [_v(-0.046, 0.008), _v(-0.036, -0.028), _v(-0.012, -0.056)], [_v(-0.054, 0.008), _v(-0.062, -0.036), _v(-0.040, -0.060), _v(-0.015, -0.060)], 6, fin)
			_fin(m, [_v(0.010, -0.062), _v(0.0, -0.064), _v(-0.010, -0.062)], [_v(0.025, -0.092), _v(0.016, -0.099), _v(0.0, -0.100), _v(-0.016, -0.099), _v(-0.025, -0.092)], 4, func(_v2: float, _h: float) -> Color: return yellow, 0.0025, Vector3.RIGHT, 1)
			_pelvics(a, _v(-0.042, 0.036), _v(-0.070, 0.012), 0.008, main, WHITE)
			_pectorals(a, Vector3(0.0175, -0.014, 0.034), Vector3(0.036, -0.012, 0.006), 0.012, main, WHITE)
		"parrot":
			var pink := Color("8d7cc6")  # The edges of the scales, purple-blue in a grown male.
			_hull(m, hull, k.rows, 12, straight, func(_band: int, z: float, up: float) -> Color:
				return main.lerp(low, 0.7 * smoothstep(-0.1, -0.8, up)).lerp(Color("c9b076"), 0.55 * smoothstep(-0.012, -0.036, z) * smoothstep(-0.070, -0.05, z)))
			for i in 9:  # Big scales, each edged in pink.
				for j in 3:
					var z := -0.050 + i * 0.0105 + 0.005 * (j % 2)
					_scale(m, hull, z, 0.60 - j * 0.46, 0.0047, 0.20, pink)
			# An orange cheek, and a stripe over the eye.
			_mark(m, hull, 4, 1, func(u: float, v: float) -> Vector2: return Vector2(lerpf(0.050, 0.089, u), lerpf(0.0, -0.46, u) + (v - 0.5) * (0.30 + 0.1 * u)), Color("dd9560"))
			_mark(m, hull, 4, 1, func(u: float, v: float) -> Vector2: return Vector2(lerpf(0.050, 0.086, u), lerpf(0.66, 0.74, u) + (v - 0.5) * 0.17), pink)
			var fin := func(_v2: float, h: float) -> Color: return pink.lerp(main, smoothstep(0.55, 0.75, h))
			_fin(m, [_v(0.031, 0.052), _v(0.034, 0.015), _v(0.026, -0.022), _v(0.012, -0.050)], [_v(0.040, 0.050), _v(0.050, 0.014), _v(0.043, -0.024), _v(0.022, -0.058)], 7, fin)
			_fin(m, [_v(-0.032, 0.002), _v(-0.024, -0.024), _v(-0.012, -0.050)], [_v(-0.040, 0.000), _v(-0.043, -0.028), _v(-0.022, -0.058)], 5, fin)
			_fin(m, [_v(0.012, -0.062), _v(0.0, -0.066), _v(-0.012, -0.062)], [_v(0.036, -0.112), _v(0.019, -0.099), _v(0.0, -0.095), _v(-0.019, -0.099), _v(-0.036, -0.112)], 6, func(v: float, _h: float) -> Color: return main.lerp(pink, smoothstep(0.24, 0.40, absf(v - 0.5))), 0.003, Vector3.RIGHT, 1)
			_pelvics(a, _v(-0.031, 0.040), _v(-0.050, 0.014), 0.007, main, pink)
			_pectorals(a, Vector3(0.0215, -0.004, 0.040), Vector3(0.050, -0.006, 0.010), 0.013, main, pink)
	_face_of(a, k)


## The far edge of one scale: a thin bow, open towards the head.
static func _scale(m: MeshKit, hull: Array, z: float, up: float, long: float, tall: float, color: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var from := m.points.size()
		for q: Vector2 in [Vector2(0.6, 1.0), Vector2(-1.0, 0.0), Vector2(-0.35, 0.0), Vector2(0.6, -1.0)]:
			var at := Vector2(z + q.x * long, up + q.y * tall)
			m._point(_skin(hull, at.x, at.y, s, 0.0008), _normal(hull, at.x, at.y, s), color, 0.0)
		_face(m, from, from + 1, from + 2)
		_face(m, from + 1, from + 3, from + 2)


static func _pelvics(a: Animal, foot: Vector3, tip: Vector3, broad: float, inner: Color, outer: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var side := Vector3(s * 0.004, 0, 0)
		_fin(a.kit, [foot + side + _v(0.004, broad), foot + side + _v(0.004, -broad)], [foot.lerp(tip, 0.4) + side * 2.0 + _v(0, broad), tip + side * 2.6, foot.lerp(tip, 0.45) + side * 2.0 + _v(0, -broad)], 3, func(_v2: float, h: float) -> Color: return inner.lerp(outer, smoothstep(0.5, 1.0, h)), 0.0018, Vector3.RIGHT, 1)


## The side fins, which do the steering, each on its own joint.
static func _pectorals(a: Animal, foot: Vector3, tip: Vector3, broad: float, inner: Color, outer: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var f := foot * Vector3(s, 1, 1)
		var t := tip * Vector3(s, 1, 1)
		a.joint("fin_l" if s < 0.0 else "fin_r", f, "body")
		var in_ := Vector3(-s * 0.004, 0, 0.003)
		_fin(a.kit, [f + in_ + _v(0.006, 0), f + in_ + _v(-0.006, 0)], [f.lerp(t, 0.55) + _v(broad * 0.8, 0), t + _v(broad * 0.55, 0), t + _v(-broad * 0.5, 0.003), f.lerp(t, 0.5) + _v(-broad * 0.8, 0)], 4, func(_v2: float, h: float) -> Color: return inner.lerp(outer, smoothstep(0.35, 1.0, h)), 0.0020, Vector3(0.6, 0, s * 0.8), 1)
	a.on("body")


## Eyes and lips. The lower lip is a joint, so that it can mouth at things.
static func _face_of(a: Animal, k: Dictionary) -> void:
	var m := a.kit
	m.glow = Figure.FACE
	var at: Vector3 = k.lips
	var r: float = k.get("mouth", 0.0030 if k.id in ["idol", "lined"] else 0.0044)
	a.on("body")
	m.ball(at + _v(r * 0.45, 0), Vector3(r * 1.1, r * 0.75, r), Color(k.lip), 6, 3)
	a.joint("jaw", at + _v(-r * 0.4, -r * 1.6), "body")
	m.ball(at + _v(-r * 0.55, -r * 0.35), Vector3(r, r * 0.7, r * 0.95), Color(k.lip).darkened(0.12), 6, 3)
	a.joint("eyes", Vector3(0, k.eye.y, k.eye.z), "body")
	var size: float = k.size * 1.12
	for s: float in [-1.0, 1.0]:
		m.xf = Transform3D(Basis.looking_at(-Vector3(0.90 * s, 0.10, 0.38).normalized()), Vector3(k.eye.x * s, k.eye.y, k.eye.z))
		m.ball(Vector3.ZERO, Vector3(size, size, size * 0.62), Color(k.iris), 8, 4)
		m.ball(Vector3(0, 0, size * 0.30), Vector3(size * 0.66, size * 0.66, size * 0.48), Figure.DARK, 7, 4)
		m.ball(Vector3(-0.22 * s, 0.30, 0.70) * size, size * 0.17, Figure.GLINT, 4, 2)
	m.xf = Transform3D.IDENTITY
	m.glow = 0.0


# --- How it moves -------------------------------------------------------------------------------------------------


static func _swim(a: Animal, much: float, rate: float, fins := 1.0) -> void:
	a.ripple("spine", much, rate, 0.85, false, 0.4)
	a.tilt("body", Vector3(clampf(-a.climb * 0.6, -0.4, 0.4), 0.30 * much * sin(a.clock * TAU * rate + 0.3), 0))
	# The side fins scull, one and then the other.
	for s: float in [-1.0, 1.0]:
		var w := sin(a.clock * 9.0 + (1.4 if s > 0.0 else 0.0))
		a.tilt("fin_l" if s < 0.0 else "fin_r", Vector3(0.18 * w, s * (-0.15 + 0.38 * w) * fins, 0))
	a.ripple("trail", 0.16, rate * 0.5, 1.2)


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].big))
	match what:
		"go":
			_swim(a, 0.17, 1.8, 0.6)
		"run":
			_swim(a, 0.24, 3.4, 0.2)
		"habit":  # A dart, a dead stop, and a turn to show its side. Then the other way.
			var n := floorf(t / 2.6)
			var k := t - n * 2.6
			var to := 1.0 if int(n) % 2 == 0 else -1.0
			var dart := smoothstep(0.0, 0.22, k)
			var back := smoothstep(1.7, 2.6, k)
			var rush := Animal.during(k, 0.0, 0.42, 0.10)
			_swim(a, 0.05 + 0.26 * rush, 1.2 + 3.0 * rush, 1.0 - rush)
			var side := smoothstep(0.30, 0.62, k) * (1.0 - back)
			a.tilt("all", Vector3(0, to * (0.35 * rush + 1.35 * side), 0))
			a.slide("all", Vector3(0.05 * to * dart * (1.0 - back), 0.012 * sin(t * 1.7), 0.15 * dart * (1.0 - back)))
			a.tilt("body", Vector3(0, 0, 0.10 * side * sin(k * 5.0)))
		"gentle":  # Comes up and mouths at the surface.
			var k := Animal.during(t, 0.0, 3.6, 0.8)
			_swim(a, 0.10 - 0.05 * k, 1.1)
			a.tilt("all", Vector3(-0.62 * k, 0, 0))
			a.slide("all", Vector3(0, 0.045 * k + 0.004 * sin(t * 6.0) * k, 0))
			a.tilt("jaw", Vector3(0.75 * k * maxf(0.0, sin(t * 7.5)), 0, 0))
		"sleep":  # Leans in close to the coral and hardly stirs.
			a.shut = true
			_swim(a, 0.025, 0.25, 0.25)
			a.tilt("body", Vector3(0.05, 0, 0.16))
		"wary":
			_swim(a, 0.04, 0.8, 1.3)
			a.watch("all", 0.4)
		_:
			_swim(a, 0.07, 0.8)
			a.glance("body", 0.30, 1.9, 0.10)
			a.tilt("jaw", Vector3(0.10 + 0.10 * sin(a.clock * 4.0), 0, 0))
