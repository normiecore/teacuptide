extends RefCounted
## Sea slugs: a soft foot under a frilled cloak, two ridged horns in front and a flower of gills on the back.
## The blue dragon is another shape altogether: it floats on its back, with fans of blue fingers.

const KINDS := [
	{"id": "clown", "name": "Clown", "skin": "ece0c8", "edge": "dcb44c", "foot": "e9dfca", "horn": "a85a7c", "gill": "b56a86", "gill_tip": "e6c9c2",
			"wide": 0.035, "long": 0.070, "high": 0.037, "mid": 0.012, "tail": -0.090, "skirt": 0.80, "frill": 0.0050, "waves": 7.0},
	{"id": "gold_edge", "name": "Gold-edged", "skin": "efeae0", "edge": "d9ac40", "foot": "efe9dd", "horn": "a83a48", "gill": "b04850", "gill_tip": "f0e9de",
			"wide": 0.038, "long": 0.070, "high": 0.034, "mid": 0.012, "tail": -0.088, "skirt": 0.74, "frill": 0.0065, "waves": 8.0},
	{"id": "dancer", "name": "Spanish dancer", "whole": 1.45, "skin": "a8433c", "edge": "f0d9cc", "foot": "9c3f39", "horn": "c4584a", "gill": "a84a44", "gill_tip": "eaa88e",
			"wide": 0.055, "long": 0.080, "high": 0.033, "mid": 0.0, "tail": -0.074, "skirt": 0.52, "frill": 0.0110, "waves": 8.0},
	{"id": "tambja", "name": "Verco's", "skin": "d6b858", "edge": "d6b858", "foot": "dcbf6a", "horn": "5078a0", "gill": "4c749e", "gill_tip": "86abc4"},
	{"id": "blue_dragon", "name": "Blue dragon", "skin": "7f9ab4", "edge": "3a4f7c", "foot": "dde2e2"},
]
const ABOUT := {"size": 0.17, "coat": "wet_skin", "speed": 0.03, "gait": "slide", "reach": 0.12}
const PLAIN := -2.51  ## For kit.glow: no clay specks, which are as big as its whole tail.
const FLOAT := 0.060  ## How high above the bottom the blue dragon hangs.


static func _pairs(list: Array) -> PackedVector2Array:
	list.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y > b.y)
	return PackedVector2Array(list)


## Everything soft bends along three joints: tail, body and front.
static func _chain(a: Animal, z: float) -> Array:
	var f := smoothstep(0.004, 0.054, z)
	var b := smoothstep(-0.022, -0.066, z)
	return [Vector2(a.names["body"], 1.0 - f - b), Vector2(a.names["front"], f), Vector2(a.names["back"], b)]


static func _soft(a: Animal) -> void:
	a._from_here(func(p: Vector3) -> PackedVector2Array: return _pairs(_chain(a, p.z)))


## A pointed finger. `path` has three points.
static func _finger(a: Animal, path: Array, wide: float, color: Color, tip: Color, dark := 0.55) -> void:
	a.kit.surf(4, 4, func(u: float, v: float) -> Vector3:
		var p: Vector3 = (path[0] as Vector3).lerp(path[1], v).lerp((path[1] as Vector3).lerp(path[2], v), v)
		var d: Vector3 = (path[2] - path[0]).normalized()
		var s := d.cross(Vector3(0.1, 1, 0.05)).normalized()
		var r: float = wide * [0.75, 1.0, 0.92, 0.6, 0.03][roundi(v * 4.0)]
		return p + (s * cos(u * TAU) + s.cross(d) * sin(u * TAU)) * r, func(_u: float, v: float, _p: Vector3) -> Color: return color.lerp(tip, smoothstep(dark, dark + 0.3, v)), true)


## A loft given from the head back. It is drawn the other way about, so that its top is its top. v is 0 at the head.
static func _body(a: Animal, path: Array, sizes: Array, color: Callable, nu: int, nv: int, cap := 0.9) -> void:
	var p := path.duplicate()
	var s := sizes.duplicate()
	p.reverse()
	s.reverse()
	a.loft(p, s, func(u: float, v: float, at: Vector3) -> Color: return color.call(u, 1.0 - v, at), nu, nv, Vector3.RIGHT, cap)


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	a.kit.glow = PLAIN
	var lift := FLOAT if k.id == "blue_dragon" else 0.0
	a.joint("body", Vector3(0, 0.004 + lift, 0))
	a.joint("front", Vector3(0, 0.006 + lift, 0.026), "body")
	a.joint("back", Vector3(0, 0.006 + lift, -0.042), "body")
	match k.id:
		"blue_dragon": _dragon(a, k)
		"tambja": _plain(a, k)
		_: _cloaked(a, k)


## The two horns: a stalk with a ridged club on it.
static func _horns(a: Animal, at: Vector3, tall: float, wide: float, stalk: Color, club: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var p := Vector3(at.x * s, at.y, at.z)
		a.joint("horn_l" if s < 0 else "horn_r", p, "front")
		var out := Vector3(0.22 * s, 1.0, 0.24).normalized() * tall
		a.kit.tube([p - out * 0.25, p + out * 0.35], [wide * 0.75, wide * 0.6], stalk, 7, 2)
		a.kit.surf(8, 11, func(u: float, v: float) -> Vector3:  # Thin leaves, one over the other.
			var i := roundi(v * 11.0)
			var r := wide * (sin(PI * pow(lerpf(0.12, 1.0, v), 0.8)) * 0.55 + 0.5) * (1.0 if i % 2 == 1 else 0.74)
			if i == 0 or i == 11:
				r *= 0.1
			return p + out * lerpf(0.28, 1.0, v) + Vector3(cos(u * TAU), 0, sin(u * TAU) * 0.9) * r,
			func(_u: float, v: float, _p: Vector3) -> Color: return club if roundi(v * 11.0) % 2 == 1 else club.darkened(0.25), true)


## A ring of feathers that opens like a flower.
static func _gills(a: Animal, at: Vector3, count: int, long: float, wide: float, base: Color, tip: Color, from := "body") -> void:
	a.joint("gills", at, from)
	a.kit.ball(at, Vector3(long * 0.24, long * 0.18, long * 0.24), base, 8, 4)
	for i in count:
		var way := (i + 0.5) * TAU / count
		var o := Vector3(sin(way), 0, cos(way))
		var s := Vector3(cos(way), 0, -sin(way))
		a.sheet(4, 7, func(u: float, v: float) -> Vector3:
			var w := (u - 0.5) * 2.0
			var toothed := 1.0 if roundi(v * 7.0) % 2 == 1 else 0.66
			var broad := wide * sin(PI * clampf(0.12 + v * 0.86, 0.0, 1.0)) * (toothed if absf(w) > 0.7 else 1.0)
			return at + o * long * (0.12 + 0.50 * v + 0.38 * v * v) + Vector3.UP * long * (0.98 * v - 0.50 * v * v * v) + s * w * broad + (o * -0.5 + Vector3.UP * 0.4) * absf(w) * broad * 0.7,
			func(u: float, v: float, _p: Vector3) -> Color: return base.lerp(tip, clampf(smoothstep(0.25, 1.0, v) * 0.8 + absf(u - 0.5) * 0.5, 0.0, 1.0)))


static func _cloaked(a: Animal, k: Dictionary) -> void:
	var skin := Color(k.skin)
	var edge := Color(k.edge)
	var foot := Color(k.foot)
	var wide: float = k.wide
	var long: float = k.long
	var high: float = k.high
	var mid: float = k.mid
	var rb: float = k.skirt
	var frill: float = k.frill
	var waves: float = k.waves
	var dancer: bool = k.id == "dancer"
	var slim := 0.66 if dancer else 1.0
	var low := 0.013 if not dancer else 0.012
	for s: float in [-1.0, 1.0]:
		var side := "frill_l" if s < 0 else "frill_r"
		a.joint(side + "1", Vector3(s * wide * rb * 0.8, low, mid + long * 0.5), "front")
		a.joint(side + "2", Vector3(s * wide * rb * 0.9, low, mid - long * 0.05), "body")
		a.joint(side + "3", Vector3(s * wide * rb * 0.8, low, mid - long * 0.6), "back")
	# The foot, with its tail out behind.
	_soft(a)
	_body(a, [Vector3(0, 0.0078, mid + long * (0.55 if dancer else 0.74)), Vector3(0, 0.0095, mid + long * 0.4), Vector3(0, 0.0095, -0.030), Vector3(0, 0.0065, lerpf(-0.030, k.tail, 0.62)), Vector3(0, 0.004, k.tail)],
			[Vector3(wide * 0.42 * slim, 0.003, 0.007), Vector3(wide * 0.62 * slim, 0.004, 0.009), Vector3(wide * 0.62 * slim, 0.004, 0.009), Vector3(wide * 0.42 * slim, 0.004, 0.006), Vector3(0.0025, 0.002, 0.0025)],
			func(u: float, _v: float, _p: Vector3) -> Color: return foot.lerp(edge, 0.85 * smoothstep(0.55, 0.05, absf(Figure.up_of(u) + 0.45)) if not dancer else 0.0), 12, 12)
	# The cloak, drawn in rings from the middle of the back out to its edge.
	var cover := func(way: float, r: float) -> Vector3:
		var q := clampf((r - rb) / (1.0 - rb), 0.0, 1.0)
		var o := Vector2(sin(way), cos(way))
		var wave := sin(way * waves + 0.7 * sin(way * 2.0 + 0.5))
		var out := r * (1.0 + 0.05 * q * cos(way * waves + 0.6))
		var narrow := 1.0 - 0.16 * smoothstep(0.1, -1.0, o.y * r)  # A little slimmer behind.
		var y := low + (high - low) * pow(maxf(1.0 - pow(minf(r / rb, 1.0), 2.0), 0.0), 0.80)
		y += (0.004 * q * q if not dancer else 0.007 * q * q) + frill * wave * pow(q, 1.25) - 0.002 * q
		y += 0.006 * smoothstep(-0.45, -0.8, o.y * r) * (0.0 if dancer else 1.0)  # Clear of the tail.
		return Vector3(o.x * wide * out * narrow, maxf(y, 0.0025), mid + o.y * long * out)
	a._from_here(func(p: Vector3) -> PackedVector2Array:
		var r := Vector2(p.x / wide, (p.z - mid) / long).length()
		var q := smoothstep(rb, 1.0, r) * smoothstep(0.0, 0.35, absf(p.x) / wide)
		var list := []
		for each: Vector2 in _chain(a, p.z):
			if each.y > 0.0:
				list.append(Vector2(each.x, each.y * (1.0 - q)))
		if q > 0.0:
			var side := "frill_l" if p.x < 0.0 else "frill_r"
			var x := clampf((mid + long * 0.5 - p.z) / (long * 0.55), 0.0, 1.9999)
			list.append(Vector2(a.names[side + str(int(x) + 1)], q * (1.0 - fposmod(x, 1.0))))
			list.append(Vector2(a.names[side + str(int(x) + 2)], q * fposmod(x, 1.0)))
		return _pairs(list).slice(0, 4))
	var rows := 12 if dancer else 11
	a.kit.surf(64 if dancer else 46, rows, func(u: float, v: float) -> Vector3:
		return cover.call(u * TAU, lerpf(0.02, 1.0, 1.0 - pow(1.0 - v, 1.25))),
		func(u: float, v: float, p: Vector3) -> Color:
			var r := 1.0 - pow(1.0 - v, 1.25)
			var c := skin
			if dancer:  # Mottled with paler red.
				var n := sin(p.x * 190.0 + 2.0 * sin(p.z * 90.0)) * sin(p.z * 140.0 + 1.0)
				c = skin.lerp(Color("cc8a78"), 0.75 * smoothstep(-0.1, 0.6, n)).darkened(0.12 * smoothstep(0.75, 0.55, r) * smoothstep(0.35, 0.5, r))
				return c.lerp(edge, smoothstep(0.86, 0.95, r) * 0.95)
			if k.id == "gold_edge":
				return c.lerp(edge, smoothstep(0.90, 0.95, r))
			c = c.lerp(edge, smoothstep(0.85, 0.92, r))
			return c, true, false)
	if k.id == "gold_edge":  # The splendid nudibranch: large red spots, no two alike.
		for each: Vector3 in [Vector3(0.25, 0.14, 1.5), Vector3(1.0, 0.44, 1.2), Vector3(-0.85, 0.46, 1.6), Vector3(0.05, 0.56, 1.1), Vector3(2.0, 0.44, 1.5), Vector3(-1.95, 0.50, 1.2), Vector3(1.5, 0.74, 1.0), Vector3(-1.35, 0.76, 1.1),
				Vector3(2.55, 0.70, 1.1), Vector3(-2.60, 0.72, 1.3), Vector3(0.62, 0.74, 1.2), Vector3(-0.30, 0.78, 0.9)]:
			_spot(a, cover, each.x, each.y, 0.0050 * each.z, Color("a8342e"))
	if k.id == "clown":  # Orange spots over the back, and small purple ones round the edge.
		for each: Vector3 in [Vector3(0.0, 0.10, 1.2), Vector3(0.5, 0.36, 1.1), Vector3(-0.42, 0.40, 1.15), Vector3(1.35, 0.42, 1.2), Vector3(-1.3, 0.45, 1.1), Vector3(2.1, 0.33, 1.1), Vector3(-2.15, 0.36, 1.2), Vector3(0.14, 0.62, 1.1), Vector3(-0.50, 0.70, 0.95),
				Vector3(0.74, 0.70, 1.0), Vector3(1.75, 0.70, 1.0), Vector3(-1.72, 0.74, 1.05), Vector3(2.45, 0.66, 0.95), Vector3(-2.5, 0.68, 1.0), Vector3(1.12, 0.74, 0.9), Vector3(-1.05, 0.72, 0.95)]:
			_spot(a, cover, each.x, each.y, 0.0044 * each.z, Color("c6703c"))
		for i in 18:
			_spot(a, cover, i * TAU / 18.0 + 0.1, 0.865, 0.0020, Color("8a4a7a"))
	a.on("front")
	for s: float in [-1.0, 1.0]:  # Feelers by the mouth.
		a.kit.tube([Vector3(s * wide * 0.20, 0.009, mid + long * 0.80), Vector3(s * wide * 0.34, 0.010, mid + long * (0.92 if dancer else 1.0) + 0.005)], [0.0042, 0.0016], foot.lerp(edge, 0.3), 6, 3)
	var at: Vector3 = cover.call(0.0, 0.62 if not dancer else 0.40)
	_horns(a, Vector3(wide * (0.27 if not dancer else 0.17), at.y - 0.001, mid + long * (0.52 if not dancer else 0.42)), 0.023 if not dancer else 0.018, 0.0046, skin, Color(k.horn))
	var back: Vector3 = cover.call(PI, 0.42 if not dancer else 0.30)
	_gills(a, back + Vector3(0, -0.002, 0), 8 if not dancer else 6, 0.022 if not dancer else 0.027, 0.0048 if not dancer else 0.0088, Color(k.gill), Color(k.gill_tip))


## A round mark lying on the cloak.
static func _spot(a: Animal, cover: Callable, way: float, r: float, size: float, color: Color) -> void:
	var at: Vector3 = cover.call(way, r)
	var one: Vector3 = (cover.call(way + 0.05, r) - at).normalized()
	var two: Vector3 = (cover.call(way, r + 0.03) - at).normalized()
	var n := two.cross(one).normalized()
	n *= signf(n.y)
	a.kit.surf(10 if size > 0.003 else 6, 1, func(u: float, v: float) -> Vector3:
		return at + (one * cos(u * TAU) + n.cross(one) * sin(u * TAU)) * size * v + n * (0.0013 - 0.0008 * v), color, true, false)


## Verco's tambja has no cloak: a smooth yellow slug, thickest in the middle.
static func _plain(a: Animal, k: Dictionary) -> void:
	var skin := Color(k.skin)
	var blue := Color(k.horn)
	var path := [Vector3(0, 0.016, 0.078), Vector3(0, 0.0205, 0.050), Vector3(0, 0.024, 0.012), Vector3(0, 0.0205, -0.030), Vector3(0, 0.011, -0.062), Vector3(0, 0.004, -0.092)]
	var sizes := [Vector3(0.0165, 0.013, 0.014), Vector3(0.0200, 0.0165, 0.0195), Vector3(0.0225, 0.021, 0.0232), Vector3(0.0185, 0.0170, 0.0197), Vector3(0.0105, 0.0095, 0.0105), Vector3(0.0022, 0.0022, 0.0032)]
	_soft(a)
	_body(a, path, sizes, func(u: float, v: float, _p: Vector3) -> Color:
		return skin.lightened(0.10 * smoothstep(-0.2, -0.8, Figure.up_of(u))).darkened(0.06 * smoothstep(0.4, 1.0, sin(v * 40.0))), 16, 20, 0.7)
	# A foot that spreads a little on the ground.
	a.sheet(6, 12, func(u: float, v: float) -> Vector3:
		var w := (u - 0.5) * 2.0
		return Vector3(w * (0.004 + 0.0175 * pow(sin(PI * clampf(0.10 + v * 0.88, 0.0, 1.0)), 0.7)), 0.0085 - 0.0060 * w * w + 0.0010 * sin(v * 40.0) * absf(w), lerpf(0.076, -0.094, v)), skin.lerp(blue, 0.12))
	# Blue marks, no two alike.
	for each: Array in [[0.060, 0.55, 0.0044, 1.4], [0.058, -0.60, 0.0040, 1.3], [0.042, 0.02, 0.0046, 1.5], [0.030, 1.10, 0.0046, 1.5], [0.034, -1.05, 0.0050, 1.3], [0.016, 0.42, 0.0052, 1.4], [0.012, -0.40, 0.0044, 1.7], [0.002, 1.25, 0.0046, 1.4], [-0.002, -1.20, 0.0050, 1.5],
			[-0.036, 0.75, 0.0042, 1.5], [-0.040, -0.70, 0.0042, 1.5], [-0.052, 0.0, 0.0036, 1.9], [-0.026, 1.40, 0.0036, 1.4], [-0.024, -1.42, 0.0036, 1.4]]:
		_patch(a, path, sizes, each[0], each[1], each[2], each[3], blue)
	a.on("front")
	for s: float in [-1.0, 1.0]:
		a.kit.tube([Vector3(s * 0.009, 0.014, 0.076), Vector3(s * 0.021, 0.012, 0.088)], [0.0052, 0.0022], blue, 6, 3)
	_horns(a, Vector3(0.0095, 0.031, 0.054), 0.024, 0.0050, skin, blue)
	_gills(a, Vector3(0, 0.0415, -0.012), 5, 0.027, 0.0082, Color(k.gill), Color(k.gill_tip))


static func _patch(a: Animal, path: Array, sizes: Array, z: float, way: float, size: float, long: float, color: Color) -> void:
	for i in path.size() - 1:
		if z <= path[i].z and z >= path[i + 1].z:
			var f: float = (path[i].z - z) / (path[i].z - path[i + 1].z)
			var c: Vector3 = (path[i] as Vector3).cubic_interpolate(path[i + 1], path[maxi(i - 1, 0)], path[mini(i + 2, 5)], f)
			var g: Vector3 = (sizes[i] as Vector3).cubic_interpolate(sizes[i + 1], sizes[maxi(i - 1, 0)], sizes[mini(i + 2, 5)], f)
			var out := Vector3(sin(way) / g.x, cos(way) / g.y, 0).normalized()
			a.kit.xf = Transform3D(Basis.looking_at(-out, Vector3(0, 0, 1)), c + Vector3(sin(way) * g.x, cos(way) * g.y, 0) * 0.985)
			a.kit.ball(Vector3.ZERO, Vector3(size, size * long, 0.0012), color, 8, 4)
			a.kit.xf = Transform3D.IDENTITY


## The blue dragon, belly up as it lives: blue above, with three pairs of fans.
static func _dragon(a: Animal, k: Dictionary) -> void:
	var skin := Color(k.skin)
	var dark := Color(k.edge)
	var silver := Color(k.foot)
	var y := FLOAT
	_soft(a)
	_body(a, [Vector3(0, y + 0.001, 0.070), Vector3(0, y + 0.001, 0.052), Vector3(0, y, 0.024), Vector3(0, y, -0.008), Vector3(0, y, -0.042), Vector3(0, y + 0.001, -0.072), Vector3(0.004, y + 0.003, -0.098)],
			[Vector2(0.0088, 0.0072), Vector2(0.0118, 0.0095), Vector2(0.0145, 0.0115), Vector2(0.0125, 0.0100), Vector2(0.0082, 0.0066), Vector2(0.0042, 0.0036), Vector2(0.0009, 0.0009)],
			func(u: float, v: float, _p: Vector3) -> Color:  # A silver band down the middle, dark blue on each side of it.
				var up := Figure.up_of(u)
				var c := silver.lerp(dark, smoothstep(0.90, 0.72, up))
				c = c.lerp(skin, smoothstep(0.50, 0.25, up))
				return c.lerp(Color("b4c0c8"), smoothstep(-0.2, -0.7, up)).lerp(dark, 0.6 * smoothstep(0.80, 0.95, v)), 16, 15, 0.6)
	a.on("front")
	for s: float in [-1.0, 1.0]:
		_finger(a, [Vector3(s * 0.005, y + 0.002, 0.070), Vector3(s * 0.009, y + 0.003, 0.077), Vector3(s * 0.013, y + 0.003, 0.080)], 0.0026, skin, dark, 0.4)
		_finger(a, [Vector3(s * 0.007, y - 0.003, 0.062), Vector3(s * 0.012, y - 0.005, 0.064), Vector3(s * 0.017, y - 0.004, 0.067)], 0.0024, skin, dark, 0.4)
	for s: float in [-1.0, 1.0]:
		var side := "frill_l" if s < 0 else "frill_r"
		# Where each fan starts, how far its arm reaches, how many fingers, how long, and which way they point.
		var fans := [[0.030, 0.017, 12, 0.040, 0.80, -1.10, "front"], [-0.014, 0.0085, 9, 0.029, 0.30, -1.15, "body"], [-0.044, 0.0045, 6, 0.019, 0.05, -1.10, "back"]]
		for i in 3:
			var f: Array = fans[i]
			var root := Vector3(s * 0.008, y, f[0])
			a.joint(side + str(i + 1), root, f[6])
			var hand := root + Vector3(s * f[1], 0.0005, -0.002)
			if i < 2:
				a.loft([root, root.lerp(hand, 0.6), hand], [Vector2(0.0085, 0.0070), Vector2(0.0068, 0.0058), Vector2(0.0075, 0.0056)], func(u: float, _v: float, _p: Vector3) -> Color: return skin.lerp(silver, 0.7 * smoothstep(0.4, 0.9, Figure.up_of(u))), 8, 4, Vector3.BACK)
			var n: int = f[2]
			for j in n:
				var x := j / (n - 1.0)
				var way := lerpf(f[4], f[5], x)
				var o := Vector3(s * cos(way), 0.10 * (1.0 if j % 2 == 0 else -1.1), sin(way))
				var l: float = f[3] * (0.48 + 0.52 * sin(PI * lerpf(0.16, 0.86, x))) * (1.0 if j % 2 == 0 else 0.80)
				var from := hand + Vector3(s * cos(way) * 0.003, 0, sin(way) * 0.0045)
				_finger(a, [from, from + o * l * 0.5 + Vector3(0, 0.0025, 0), from + o * l + Vector3(0, -0.001, -0.10 * l)], 0.0030 if i < 2 else 0.0025, skin.lerp(silver, 0.45), dark)


## Waves running back along both edges.
static func _ripple(a: Animal, much: float, rate: float) -> void:
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var wave := sin(a.clock * TAU * rate - i * 1.5 + (0.6 if s > 0 else 0.0))
			a.tilt(("frill_l" if s < 0 else "frill_r") + str(i + 1), Vector3(0, 0, s * (0.05 + much * wave)))


static func _horn(a: Animal, by: Vector3, out := 1.0) -> void:
	for s: float in [-1.0, 1.0]:
		var part := "horn_l" if s < 0 else "horn_r"
		a.tilt(part, Vector3(by.x, by.y, s * by.z))
		a.swell(part, Vector3(1.0, out, 1.0))


static func _dragon_act(a: Animal, what: String, t: float) -> void:
	var c := a.clock
	var hard := clampf(a.pace / float(ABOUT.speed), 0.0, 1.0)
	var k := 0.0
	var reach := 0.10
	a.slide("all", Vector3(0, 0.004 * sin(c * 1.3), 0))
	a.tilt("all", Vector3(0.04 * sin(c * 1.1), 0, 0.06 * sin(c * 0.8)))
	match what:
		"habit":  # Turns slowly, opening and closing its fans.
			k = smoothstep(0.0, 1.0, t)
			reach = 0.34
			a.tilt("all", Vector3(0, 0.55 * sin(t * 0.55), 0))
			a.tilt("front", Vector3(-0.12 * k, 0.32 * k * sin(t * 1.1), 0))
			a.tilt("back", Vector3(0, 0.45 * k * sin(t * 1.1 - 0.9), 0))
		"gentle":  # Lifts the front fans, and turns towards you.
			k = Animal.during(t, 0.0, 3.6, 0.7)
			a.tilt("front", Vector3(-0.28 * k, 0.25 * k * sin(t * 1.7), 0))
			a.tilt("back", Vector3(-0.15 * k, -0.25 * k * sin(t * 1.7), 0))
			reach = 0.10 + 0.14 * k
		"sleep":
			reach = 0.03
			a.tilt("back", Vector3(0, 0.35, 0))
		"wary":
			reach = 0.02
			a.tilt("front", Vector3(0.12, 0, 0))
		_:
			a.tilt("front", Vector3(0, 0.12 * sin(c * 0.7), 0))
			a.tilt("back", Vector3(0, 0.22 * sin(c * 0.7 - 1.0), 0))
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var wave := sin(c * (1.3 + hard) - i * 0.9 + (0.0 if s > 0 else 0.35))
			a.tilt(("frill_l" if s < 0 else "frill_r") + str(i + 1), Vector3(0, s * wave * reach * 1.1, s * (0.04 + wave * reach) + (s * 0.30 * k if what == "gentle" and i == 0 else 0.0)))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("whole", 1.0)))  # How big it is beside the other kinds.
	if KINDS[a.kind].id == "blue_dragon":
		_dragon_act(a, what, t)
		return
	var c := a.clock
	match what:
		"go", "run", "swim", "fly":  # A slow glide: it draws out, then the tail catches up.
			var x := sin(c * 1.5)
			_ripple(a, 0.20, 0.55)
			a.swell("front", Vector3(1.0 - 0.02 * x, 1.0 - 0.03 * x, 1.0 + 0.07 * x))
			a.swell("back", Vector3(1.0, 1.0, 1.0 - 0.07 * x))
			a.tilt("front", Vector3(-0.03 * (1.0 + sin(c * 0.9)), 0.12 * sin(c * 0.55), 0))
			a.tilt("back", Vector3(0, 0.12 * sin(c * 0.55 - 1.2), 0))
			a.tilt("gills", Vector3(-0.10 + 0.05 * sin(c * 1.9), 0, 0.05 * sin(c * 1.3)))
			_horn(a, Vector3(0.12 + 0.05 * sin(c * 1.1), 0, 0))
		"habit":  # Lifts its front and sways, while the gills open wide.
			var k := smoothstep(0.0, 1.4, t)
			var open := 1.0 + (0.24 + 0.08 * sin(c * 1.7)) * k
			_ripple(a, 0.16 + 0.16 * k, 0.55)
			a.tilt("front", Vector3((-0.62 - 0.08 * sin(c * 1.1)) * k, 0.34 * sin(t * 1.15) * k, 0.10 * sin(t * 1.15) * k))
			a.swell("gills", Vector3(open, 1.0 + 0.10 * k, open))
			_horn(a, Vector3(0.22 * k + 0.10 * sin(c * 1.6), 0, -0.14 * k), 1.0 + 0.12 * k)
		"gentle":  # Stretches up towards your shadow.
			var k := Animal.during(t, 0.0, 3.6, 1.0)
			_ripple(a, 0.10, 0.4)
			a.swell("front", Vector3(1.0 - 0.07 * k, 1.0, 1.0 + 0.16 * k))
			a.tilt("front", Vector3(-0.72 * k, 0.14 * k * sin(t * 1.8), 0))
			_horn(a, Vector3(0.30 * k + 0.08 * k * sin(t * 3.2), 0, -0.10 * k), 1.0 + 0.22 * k)
			a.swell("gills", Vector3(1.0 + 0.12 * k, 1.0, 1.0 + 0.12 * k))
		"sleep":  # Horns and gills drawn in.
			a.breathe("body", 0.02, 0.15)
			a.swell("gills", Vector3(0.55, 0.45, 0.55))
			_horn(a, Vector3(0.3, 0, 0), 0.5)
			a.swell("front", Vector3(1.03, 0.94, 0.93))
			a.tilt("back", Vector3(0, 0.30, 0))
		"wary":
			a.swell("gills", Vector3(0.40, 0.30, 0.40))
			_horn(a, Vector3.ZERO, 0.45)
			a.swell("front", Vector3(1.04, 0.96, 0.90))
		_:
			_ripple(a, 0.07, 0.3)
			var beat := 1.0 + 0.05 * sin(c * 1.4)
			a.swell("gills", Vector3(beat, 1.0, beat))
			a.glance("front", 0.16, 4.5, 0.0)
			for s: float in [-1.0, 1.0]:  # Each horn feels about for itself.
				a.tilt("horn_l" if s < 0 else "horn_r", Vector3(0.12 * sin(c * 0.9 + s), 0, 0.10 * sin(c * 0.7 + s * 1.7)))
