extends RefCounted
## Big friendly fish of the reef: heavy, thick-lipped and small-eyed. The two blue gropers and the Maori wrasse are wrasses, and
## the mottled one is a true groper with a bigger mouth. `hull` is z, back, belly and half width from the tail to the snout, and
## `rows` is where its rings are, with a z given twice where one colour stops and another begins. The hull is as reef_fish.gd has it.

const KINDS := [
	{"id": "male", "name": "Eastern blue, male", "main": "2f549c", "low": "4470b0", "mark": "223f80", "fin": "3059a6", "edge": "5f94cc", "lip": "7f9fc4", "iris": "93765a",
		"eye": Vector3(0.0640, 0.066, 0.268), "size": 0.0165, "mouth": Vector3(0.042, -0.026, 0.383), "deep": 0.070,
		"hull": [[-0.285, 0.050, -0.050, 0.018], [-0.225, 0.054, -0.054, 0.028], [-0.110, 0.108, -0.106, 0.058], [0.020, 0.142, -0.134, 0.084], [0.140, 0.145, -0.130, 0.092], [0.240, 0.128, -0.110, 0.080], [0.310, 0.099, -0.090, 0.066], [0.355, 0.060, -0.072, 0.052], [0.385, 0.012, -0.050, 0.032]]},
	{"id": "female", "name": "Eastern blue, female", "whole": 0.86, "main": "8a5442", "low": "b0806a", "mark": "693529", "fin": "94604c", "edge": "b98a72", "lip": "c09a86", "iris": "a07c58",
		"eye": Vector3(0.0520, 0.052, 0.276), "size": 0.0165, "mouth": Vector3(0.036, -0.018, 0.386), "deep": 0.062,
		"hull": [[-0.285, 0.044, -0.044, 0.016], [-0.225, 0.047, -0.047, 0.025], [-0.110, 0.092, -0.092, 0.050], [0.020, 0.121, -0.118, 0.073], [0.140, 0.122, -0.115, 0.080], [0.240, 0.096, -0.094, 0.069], [0.310, 0.070, -0.077, 0.058], [0.356, 0.040, -0.058, 0.045], [0.387, 0.004, -0.038, 0.027]]},
	{"id": "queensland", "name": "Queensland groper, half grown", "whole": 1.12, "main": "d6b456", "low": "e6d29a", "mark": "33303a", "fin": "d8b244", "edge": "e6c65c", "lip": "8f7c52", "iris": "8f7a50",
		"eye": Vector3(0.0610, 0.056, 0.278), "size": 0.0155, "mouth": Vector3(0.060, -0.030, 0.378), "deep": 0.120,
		"hull": [[-0.280, 0.054, -0.052, 0.022], [-0.220, 0.060, -0.058, 0.034], [-0.110, 0.104, -0.100, 0.062], [0.020, 0.132, -0.128, 0.088], [0.140, 0.129, -0.130, 0.096], [0.240, 0.098, -0.116, 0.088], [0.310, 0.062, -0.094, 0.074], [0.360, 0.026, -0.070, 0.056], [0.388, 0.000, -0.050, 0.036]]},
	{"id": "maori", "name": "Maori wrasse", "whole": 1.20, "main": "4d8f88", "low": "86b09c", "mark": "2f6470", "fin": "4b8c8e", "edge": "d9c268", "lip": "8fb8aa", "iris": "a89060",
		"eye": Vector3(0.0710, 0.044, 0.262), "size": 0.0165, "mouth": Vector3(0.046, -0.040, 0.380), "deep": 0.072,
		"hull": [[-0.285, 0.056, -0.056, 0.018], [-0.225, 0.062, -0.060, 0.030], [-0.110, 0.116, -0.112, 0.060], [0.020, 0.146, -0.143, 0.086], [0.130, 0.160, -0.143, 0.093], [0.210, 0.182, -0.130, 0.086], [0.270, 0.172, -0.114, 0.074], [0.320, 0.118, -0.098, 0.062], [0.358, 0.044, -0.080, 0.050], [0.382, -0.004, -0.060, 0.032]]},
]
const ROWS := [-0.283, -0.250, -0.215, -0.175, -0.135, -0.095, -0.055, -0.015, 0.025, 0.065, 0.105, 0.145, 0.185, 0.220, 0.250, 0.280, 0.308, 0.332, 0.352, 0.368, 0.380]
const ABOUT := {"size": 0.80, "coat": "scale", "speed": 0.42, "gait": "swim", "wave": 0.10, "beat": 0.6, "swims": true, "hidden": ["sand"], "reach": 0.6}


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


## The same place on the flat faces that the body is really drawn with, `nu` round, so that marks lie close to it.
static func _on(hull: Array, z: float, up: float, s: float, proud: float, nu: int) -> Vector3:
	var x := acos(clampf(-up, -1.0, 1.0)) / TAU * nu
	var i := minf(floorf(x), nu * 0.5 - 1.0)
	var j := 0
	while j < ROWS.size() - 2 and z > float(ROWS[j + 1]):
		j += 1
	var k := (z - float(ROWS[j])) / (float(ROWS[j + 1]) - float(ROWS[j]))
	var low := -cos(i / nu * TAU)
	var high := -cos((i + 1.0) / nu * TAU)
	var a := _skin(hull, ROWS[j], low, s).lerp(_skin(hull, ROWS[j + 1], low, s), k)
	var b := _skin(hull, ROWS[j], high, s).lerp(_skin(hull, ROWS[j + 1], high, s), k)
	return a.lerp(b, x - i) + _normal(hull, z, clampf(up, -0.995, 0.995), s) * proud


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
		m._point(Vector3(0, (r.x + r.y) * 0.5, z + (-0.004 if first else 0.004)), Vector3(0, 0, -1 if first else 1), paint.call(0 if first else band, z, 0.0), 0.0)
		for i in nu:
			_face(m, ring + i, ring + i + 1, from)


## A triangle that faces the way that its normals say.
static func _face(m: MeshKit, a: int, b: int, c: int) -> void:
	var cross := (m.points[c] - m.points[a]).cross(m.points[b] - m.points[a])
	if cross.length_squared() < 1e-16:
		return
	m.indices.append_array([a, b, c] if cross.dot(m.normals[a] + m.normals[b] + m.normals[c]) > 0.0 else [a, c, b])


## A mark laid on both sides. `where` takes (u, v) and gives z and up.
static func _mark(m: MeshKit, hull: Array, nu: int, nv: int, where: Callable, color: Variant, proud := 0.0022) -> void:
	for s: float in [-1.0, 1.0]:
		var from := m.points.size()
		for j in nv + 1:
			for i in nu + 1:
				var q: Vector2 = where.call(float(i) / nu, float(j) / nv)
				m._point(_on(hull, q.x, q.y, s, proud, NU), _normal(hull, q.x, q.y, s), color if color is Color else color.call(float(i) / nu, float(j) / nv), 0.0)
		for j in nv:
			for i in nu:
				var a := from + j * (nu + 1) + i
				_face(m, a, a + 1, a + nu + 1)
				_face(m, a + 1, a + nu + 2, a + nu + 1)


## A small round or lozenge mark on both sides.
static func _dot(m: MeshKit, hull: Array, z: float, up: float, long: float, tall: float, color: Color, sides := 4, proud := 0.0022) -> void:
	for s: float in [-1.0, 1.0]:
		var from := m.points.size()
		for i in sides:
			var t := i * TAU / sides
			var q := Vector2(z + cos(t) * long, up + sin(t) * tall)
			m._point(_on(hull, q.x, q.y, s, proud, NU), _normal(hull, q.x, q.y, s), color, 0.0)
		for i in range(1, sides - 1):
			_face(m, from, from + i, from + i + 1)


const NU := 20  ## Faces round the body.


static func _along(list: Array, t: float) -> Vector3:
	var x := clampf(t, 0.0, 1.0) * (list.size() - 1)
	var i := mini(int(x), list.size() - 2)
	var a: Vector3 = list[i]
	var b: Vector3 = list[i + 1]
	return a.cubic_interpolate(b, list[i - 1] if i > 0 else a * 2.0 - b, list[i + 2] if i + 2 < list.size() else b * 2.0 - a, x - i)


## A fin with two sides, from its foot, which is inside the body, to its edge. `paint` takes (along, out).
static func _fin(m: MeshKit, foot: Array, edge: Array, nv: int, paint: Callable, thick := 0.0080, out := Vector3.RIGHT, steps := 2) -> void:
	m.surf(steps * 2, nv, func(u: float, v: float) -> Vector3:
		var h := 1.0 - absf(u * 2.0 - 1.0)
		var side := signf(0.5 - u) if absf(u - 0.5) > 0.01 else 0.0
		return _along(foot, v).lerp(_along(edge, v), h) + out * side * thick * (1.0 - 0.75 * h) * (0.25 + sin(PI * clampf(v, 0.0, 1.0))),
		func(u: float, v: float, _p: Vector3) -> Color: return paint.call(v, 1.0 - absf(u * 2.0 - 1.0)))


static func _v(y: float, z: float) -> Vector3:
	return Vector3(0, y, z)


## The far edge of one scale: a thin bow, open towards the head.
static func _scale(m: MeshKit, hull: Array, z: float, up: float, long: float, tall: float, color: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var from := m.points.size()
		for q: Vector2 in [Vector2(0.6, 1.0), Vector2(-1.0, 0.0), Vector2(-0.35, 0.0), Vector2(0.6, -1.0)]:
			var at := Vector2(z + q.x * long, up + q.y * tall)
			m._point(_on(hull, at.x, at.y, s, 0.0022, NU), _normal(hull, at.x, at.y, s), color, 0.0)
		_face(m, from, from + 1, from + 2)
		_face(m, from + 1, from + 3, from + 2)


# --- Each one -----------------------------------------------------------------------------------------------------


static func _some(n: float) -> float:
	return fposmod(sin(n * 78.233 + 3.7) * 43758.5453, 1.0)


## The black blotches of a half-grown Queensland groper: three broken bars, and yellow let in between them. 0 to 1.
static func _blotch(z: float, up: float) -> float:
	var bar := sin((z + 0.030 * sin(up * 4.1 + 0.6)) * 25.0 + 0.55) + 0.55 * sin(up * 5.2 + z * 31.0) + 0.35 * sin(z * 66.0 - up * 7.0)
	return smoothstep(-0.30, 0.05, bar)


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var hull: Array = k.hull
	var main := Color(k.main)
	var low := Color(k.low)
	var mark := Color(k.mark)
	var fin := Color(k.fin)
	var edge := Color(k.edge)
	var m := a.kit
	a.joint("body", Vector3(0, 0, 0.12))
	a.bend("spine", [_v(0, 0.060), _v(0, -0.050), _v(0, -0.150), _v(0, -0.240), _v(0, -0.400)], "body")
	var behind: Callable = a._hang  # The head keeps still upon the body, so that eyes, lips and marks stay on it.
	var body: int = a.names["body"]
	var first: int = a.names["spine_1"]
	a._from_here(func(p: Vector3) -> PackedVector2Array:
		if p.z <= 0.060:
			return behind.call(p)
		var f := smoothstep(0.060, 0.150, p.z)
		return PackedVector2Array([Vector2(body, 0.5 + 0.5 * f), Vector2(first, 0.5 - 0.5 * f)]))
	var spotted: bool = k.id == "queensland"
	var maori: bool = k.id == "maori"
	_hull(m, hull, ROWS, NU, func(_z: float, _up: float) -> float: return 0.0, func(_band: int, z: float, up: float) -> Color:
		var c := main.lerp(low, 0.8 * smoothstep(-0.2, -0.95, up)).darkened(0.10 * smoothstep(0.4, 1.0, up))
		match k.id:
			"queensland":
				return main.lerp(low, 0.8 * smoothstep(-0.4, -1.0, up)).lerp(mark, 0.95 * _blotch(z, up) * smoothstep(-1.05, -0.75, up))
			"maori":  # Bluer over the face and hump.
				return c.lerp(Color("5a93b0"), 0.75 * smoothstep(0.17, 0.25, z))
			"male":  # A little darker on the face.
				return c.lerp(mark, 0.35 * smoothstep(0.24, 0.32, z) * smoothstep(-0.6, 0.2, up))
		return c.lerp(low, 0.35 * smoothstep(0.26, 0.36, z)))
	if spotted:
		# Pale spots on the black, dark ones on the yellow.
		for i in 40:
			var z := lerpf(-0.24, 0.33, _some(i * 3.0))
			var up := lerpf(-0.62, 0.86, _some(i * 5.0 + 1.0))
			var on := _blotch(z, up)
			if on < 0.12 or on > 0.88:
				if Vector2(z - 0.278, (up - 0.35) * 0.1).length() > 0.05:
					_dot(m, hull, z, up, 0.0055 + 0.0045 * _some(i * 7.0), 0.060 + 0.04 * _some(i * 7.0), main if on > 0.5 else mark, 6)
	else:
		# Big heavy scales. The Maori wrasse has a dark stroke down each, the others a dark edge.
		for i in 11:
			for j in 6:
				var z := -0.225 + i * 0.037 + 0.0185 * (j % 2)
				var up: float = [0.88, 0.62, 0.32, 0.0, -0.32, -0.62][j]
				if z > (0.17 if j > 1 else 0.15):
					continue
				if maori and j == 5:
					continue
				elif maori:
					_dot(m, hull, z, up, 0.0036, 0.105, mark, 4)
				else:
					_scale(m, hull, z, up, 0.0125, 0.15 if j > 0 else 0.10, mark)
	_fins(a, k, main, mark, fin, edge)
	# The maze over a Maori wrasse's face, and the two black lines behind its eye.
	if maori:
		var line := Color("b5ab84")
		for q: Array in [[0.300, 0.96, 0.200, 0.80], [0.318, 0.80, 0.215, 0.62], [0.344, 0.56, 0.292, 0.14], [0.345, 0.00, 0.205, -0.12], [0.340, -0.22, 0.200, -0.32], [0.318, -0.50, 0.210, -0.60]]:
			_line(m, hull, Vector2(q[0], q[1]), Vector2(q[2], q[3]), 0.0040, 0.062, line, 9)
		for y: float in [0.33, 0.17]:
			_line(m, hull, Vector2(0.238, y), Vector2(0.165, y + 0.02), 0.0042, 0.030, Color("28303a"), 5)
	elif k.id == "male":  # Fine pale lines out from the eye.
		for q: Array in [[0.292, 0.36, 0.335, 0.22], [0.246, 0.50, 0.205, 0.56], [0.247, 0.38, 0.205, 0.33], [0.290, 0.56, 0.318, 0.62]]:
			_line(m, hull, Vector2(q[0], q[1]), Vector2(q[2], q[3]), 0.0028, 0.012, Color("c98f62"), 3)
	# The edge of the gill cover.
	_mark(m, hull, 1, 10, func(u: float, v: float) -> Vector2:
		var up := sin(lerpf(-1.0, 0.75, v))
		return Vector2(0.158 - 0.022 * (1.0 - up * up) + (u - 0.5) * 0.007 * sin(PI * clampf(v, 0.08, 0.92)), up), main.lerp(mark, 0.7).darkened(0.25) if not spotted else Color("4a4336"), 0.0030)
	_mouth(a, k, main)


## A thin wavy line drawn on both sides. `from` and `to` are z and up.
static func _line(m: MeshKit, hull: Array, from: Vector2, to: Vector2, half: float, wave: float, color: Color, steps: int) -> void:
	_mark(m, hull, 1, ceili(steps * 1.25), func(u: float, v: float) -> Vector2:
		var p := from.lerp(to, v)
		var r := _at(hull, p.x)
		return Vector2(p.x, p.y + wave * sin(v * steps * 1.15) + (u - 0.5) * 2.0 * half / ((r.x - r.y) * 0.5) * (0.35 + 0.65 * sin(PI * v))), color, 0.0036)


static func _fins(a: Animal, k: Dictionary, main: Color, mark: Color, fin: Color, edge: Color) -> void:
	var m := a.kit
	var hull: Array = k.hull
	var spotted: bool = k.id == "queensland"
	var paint := func(v: float, h: float) -> Color:
		var c := main.lerp(fin, smoothstep(0.1, 0.5, h))
		if spotted:
			return c.lerp(mark, 0.9 * smoothstep(0.35, 0.75, sin(v * 21.0 + h * 2.2)) * smoothstep(1.05, 0.70, h))
		return c.lerp(edge, 0.75 * smoothstep(0.80, 1.0, h))
	# The back fin runs nearly the whole way: low spines, then soft rays that are taller and rounded.
	var foot := []
	var top := []
	for q: Array in ([[0.165, 0.006, 0.0], [0.135, 0.042, 0.01], [0.060, 0.044, 0.01], [-0.010, 0.036, 0.01], [-0.075, 0.072, 0.02], [-0.140, 0.082, 0.045], [-0.190, 0.022, 0.030]] if spotted \
			else [[0.170, 0.004, 0.0], [0.135, 0.026, 0.005], [0.060, 0.036, 0.01], [-0.010, 0.038, 0.012], [-0.075, 0.048, 0.02], [-0.140, 0.054, 0.045], [-0.190, 0.016, 0.040]]):
		var y := _at(hull, q[0]).x
		foot.append(_v(y - 0.014, q[0]))
		top.append(_v(y + q[1], q[0] - q[2]))
	_fin(m, foot, top, 16 if spotted else 10, paint, 0.007)
	foot = []
	top = []
	for q: Array in [[-0.040, 0.004, 0.0], [-0.075, 0.046, 0.015], [-0.130, 0.066 if spotted else 0.050, 0.040], [-0.185, 0.018, 0.040]]:
		var y := _at(hull, q[0]).y
		foot.append(_v(y + 0.014, q[0]))
		top.append(_v(y - q[1], q[0] - q[2]))
	_fin(m, foot, top, 9 if spotted else 6, paint, 0.007)
	# Tail: rounded, or for the blue gropers cut off nearly straight.
	var tall: float = _at(hull, -0.283).x - 0.004
	var end := [_v(0.078, -0.315), _v(0.082, -0.372), _v(0.044, -0.399), _v(0.0, -0.405), _v(-0.044, -0.399), _v(-0.082, -0.372), _v(-0.078, -0.315)]
	if k.id in ["male", "female"]:
		end = [_v(0.070, -0.318), _v(0.090, -0.392), _v(0.046, -0.394), _v(0.0, -0.390), _v(-0.046, -0.394), _v(-0.090, -0.392), _v(-0.070, -0.318)]
	_fin(m, [_v(tall, -0.262), _v(0, -0.272), _v(-tall, -0.262)], end, 16 if spotted else 12, paint, 0.012, Vector3.RIGHT, 2)
	# Hip fins, under the shoulders.
	for s: float in [-1.0, 1.0]:
		var y := _at(hull, 0.090).y
		_fin(m, [Vector3(s * 0.034, y + 0.020, 0.108), Vector3(s * 0.034, y + 0.016, 0.066)], [Vector3(s * 0.050, y - 0.026, 0.078), Vector3(s * 0.060, y - 0.056, 0.026), Vector3(s * 0.048, y - 0.024, 0.020), Vector3(s * 0.042, y + 0.004, 0.040)], 5, paint, 0.006, Vector3.RIGHT, 2)
	# Side fins: broad paddles, which do most of the slow work.
	for s: float in [-1.0, 1.0]:
		var f := Vector3(s * (_at(hull, 0.115).z - 0.004), -0.030, 0.118)
		a.joint("fin_l" if s < 0.0 else "fin_r", f, "body")
		var paddle := []
		for q: Vector3 in [Vector3(0.012, 0.034, -0.020), Vector3(0.036, 0.052, -0.072), Vector3(0.050, 0.024, -0.112), Vector3(0.050, -0.022, -0.108), Vector3(0.036, -0.050, -0.066), Vector3(0.012, -0.034, -0.014)]:
			paddle.append(f + q * Vector3(s, 1, 1))
		_fin(m, [f + Vector3(-s * 0.012, 0.022, 0.004), f + Vector3(-s * 0.012, -0.022, 0.004)], paddle, 6, paint, 0.007, Vector3(0.93, 0, s * 0.36), 2)
	a.on("body")


## The place on the skin at this height and z, on the +x side.
static func _beside(hull: Array, y: float, z: float, proud: float) -> Vector3:
	var r := _at(hull, z)
	return _skin(hull, z, clampf((y - (r.x + r.y) * 0.5) / ((r.x - r.y) * 0.5), -0.98, 0.98), 1.0, proud)


static func _mouth(a: Animal, k: Dictionary, main: Color) -> void:
	var m := a.kit
	m.glow = Figure.FACE
	var at: Vector3 = k.mouth  # x is how wide it is.
	var deep: float = k.deep
	var lip := Color(k.lip)
	var fat := 0.0165 if k.id != "maori" else 0.0190
	var hull: Array = k.hull
	# Dark inside, which shows only when the jaw drops.
	a.on("body")
	m.ball(Vector3(0, at.y, at.z - 0.022), Vector3(at.x * 0.80, 0.020, 0.034), Color("3a2529"), 8, 5)
	var corner := _beside(hull, at.y - 0.010, at.z - deep, 0.0)
	var cheek := _beside(hull, at.y, at.z - deep * 0.34, -fat * 0.45)
	var flip := Vector3(-1, 1, 1)
	var round_ := func(up: float, out: float) -> Array:
		return [corner * flip, (cheek + _v(up * 0.7, 0)) * flip, Vector3(0, at.y + up, at.z + out), cheek + _v(up * 0.7, 0), corner]
	m.tube(round_.call(fat * 0.75, 0.010), [fat * 0.40, fat * 0.95, fat * 1.10, fat * 0.95, fat * 0.40], lip, 7, 10)
	a.joint("jaw", Vector3(0, corner.y, corner.z), "body")
	m.tube(round_.call(-fat * 0.85, 0.004), [fat * 0.40, fat * 0.90, fat * 1.05, fat * 0.90, fat * 0.40], lip.darkened(0.10), 7, 10)
	# The chin goes with it.
	m.ball(Vector3(0, at.y - fat * 1.5, at.z - deep * 0.50), Vector3(cheek.x * 0.95, 0.024, deep * 0.46), main.lerp(Color(k.low), 0.6), 8, 4)
	# Small eyes, each of which can roll by itself.
	var eye: Vector3 = k.eye
	var size: float = k.size
	a.joint("eyes", Vector3(0, eye.y, eye.z), "body")
	for s: float in [-1.0, 1.0]:
		var p := _beside(hull, eye.y, eye.z, -size * 0.08) * Vector3(s, 1, 1)
		var facing := Transform3D(Basis.looking_at(-Vector3(0.88 * s, 0.10, 0.46).normalized()), p)
		a.on("eyes")
		m.xf = facing
		m.ball(Vector3(0, 0, -size * 0.10), Vector3(size * 1.25, size * 1.25, size * 0.62), main.lerp(Color(k.mark), 0.45), 9, 4)
		m.ball(Vector3.ZERO, Vector3(size, size, size * 0.78), Color(k.iris), 10, 6)
		m.xf = Transform3D.IDENTITY
		a.joint("look_l" if s < 0.0 else "look_r", p, "eyes")
		m.xf = facing
		m.ball(Vector3(0, 0, size * 0.36), Vector3(0.62, 0.62, 0.54) * size, Figure.DARK, 9, 5)
		m.ball(Vector3(-0.20 * s, 0.28, 0.80) * size, size * 0.15, Figure.GLINT, 5, 3)
		m.xf = Transform3D.IDENTITY
	m.glow = 0.0
	# A mouthful of sand on its way out.
	a.joint("sand", Vector3(0, at.y - 0.005, at.z + 0.012), "body")
	for i in 8:
		var r := 0.010 + 0.024 * _some(i * 2.0)
		var t := i * 2.4
		m.ball(Vector3(cos(t) * r, at.y - 0.012 + sin(t) * r * 0.75, at.z + 0.030 + 0.065 * _some(i * 4.0 + 1.0)), Vector3(1.0, 0.8, 1.0) * (0.014 + 0.013 * _some(i + 9.0)), Color("d8c498").lerp(Color("c2a877"), _some(i * 6.0)), 6, 3)


# --- How it moves -------------------------------------------------------------------------------------------------


## Mostly on its side fins, as wrasses do, with the tail following along.
static func _swim(a: Animal, much: float, rate: float, row := 1.0) -> void:
	a.ripple("spine", much, rate, 0.8, false, 0.45)
	a.tilt("body", Vector3(clampf(-a.climb * 0.4, -0.35, 0.35), 0.30 * much * sin(a.clock * TAU * rate + 0.4), 0))
	for s: float in [-1.0, 1.0]:
		var w := sin(a.clock * 3.4 + (0.6 if s > 0.0 else 0.0))
		a.tilt("fin_l" if s < 0.0 else "fin_r", Vector3(0.10 * cos(a.clock * 3.4) * row, s * (-0.18 + 0.30 * w) * row, s * 0.24 * w * row))


## Both eyes roll: up is towards the sky, on towards the front.
static func _eye(a: Animal, up: float, on := 0.0) -> void:
	for s: float in [-1.0, 1.0]:
		a.tilt("look_l" if s < 0.0 else "look_r", Vector3(0, -s * on, s * up))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("whole", 1.0)))  # How big it is beside the other kinds.
	match what:
		"go":
			_swim(a, 0.10, 0.62)
			_eye(a, 0.0, 0.15 * a.chance(floorf(a.clock * 0.7)))
		"run":
			_swim(a, 0.17, 1.3, 0.3)
		"habit":  # Noses down for a mouthful of sand, comes level, and blows it out in front.
			var k := fposmod(t, 6.0)
			var down := Animal.during(k, 0.0, 2.3, 0.9)
			var bite := Animal.during(k, 1.0, 1.55, 0.2)
			var blow := Animal.during(k, 2.9, 3.7, 0.18)
			_swim(a, 0.045, 0.4, 1.0 + 0.5 * down)
			a.tilt("all", Vector3(0.80 * down - 0.10 * blow, 0, 0))
			a.slide("all", Vector3(0, -0.06 * down, -0.05 * blow))
			a.tilt("jaw", Vector3(0.50 * bite + 0.42 * blow + 0.10 * Animal.during(k, 1.7, 2.9, 0.2) * sin(k * 16.0), 0, 0))
			_eye(a, -0.25 * down + 0.2 * blow, 0.25 * down)
			if k > 2.95 and k < 5.0:
				var out := (k - 2.95) / 2.05
				a.show_part("sand", lerpf(0.35, 1.9, sqrt(out)) * smoothstep(1.0, 0.72, out))
				a.slide("sand", Vector3(0, -0.13 * out * out, 0.13 * sqrt(out)))
		"gentle":  # Stops alongside, leans over, and rolls an eye up at you.
			var k := Animal.during(t, 0.0, 3.6, 0.7)
			_swim(a, 0.08 - 0.055 * k, 0.45)
			# Whichever side you are on comes up.
			a.tilt("all", Vector3(-0.10 * k, 0, 0.32 * k * (-1.0 if a.near.x < 0.0 else 1.0)))
			_eye(a, k * (0.42 + 0.10 * sin(t * 2.3)), 0.10 * k)
			a.tilt("jaw", Vector3(0.06 * k * (1.0 + sin(t * 3.0)), 0, 0))
		"sleep":
			a.shut = true
			_swim(a, 0.015, 0.18, 0.25)
			a.tilt("body", Vector3(0.04, 0, 0.10))
		"wary":
			_swim(a, 0.03, 0.4, 0.8)
			_eye(a, 0.15, 0.25)
		_:
			_swim(a, 0.055, 0.35)
			_eye(a, 0.22 * a.chance(floorf(a.clock * 0.55)), 0.28 * a.chance(floorf(a.clock * 0.55) + 0.5))
			a.tilt("jaw", Vector3(0.04 + 0.04 * sin(a.clock * 1.9), 0, 0))
