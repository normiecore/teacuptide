extends RefCounted
## Sea dragons: a long pipe of a snout, an arched neck, a deep chest and a thin tail, hung about with flaps like weed. The leafy
## one is nearly all leaves, and the ruby one has none.

const KINDS := [
	{"id": "weedy", "name": "Common weedy", "coat": "96604e", "under": "c09a74", "bar": "5f6590", "spot": "e2c46c", "flap": "7a4458", "flap_tip": "432c44", "eye": "d9a852"},
	{"id": "olive", "name": "Olive weedy", "coat": "8f8a5e", "under": "c6bc8c", "bar": "6a8296", "spot": "efe2a4", "flap": "6f6440", "flap_tip": "473c3c", "eye": "e0bc60"},
	{"id": "leafy", "name": "Leafy", "whole": 0.92, "coat": "ae9c66", "under": "d6c896", "bar": "ece4c8", "spot": "d8c47c", "flap": "8e9660", "flap_tip": "66724a", "eye": "dcb45c"},
	{"id": "ruby", "name": "Ruby", "whole": 0.76, "coat": "843a3e", "under": "a45a58", "bar": "d79a98", "spot": "e0b0a8", "flap": "9c4040", "flap_tip": "9c4040", "eye": "d8a060"},
]
const ABOUT := {"size": 0.60, "speed": 0.12, "gait": "swim", "swims": true, "reach": 0.25}
const PLAIN := -2.51  ## For kit.glow: no clay specks, which are as big as its whole head.

## From the tip of the tail to the mouth: z, y, half width, half height.
const WEEDY := [[-0.300, -0.040, 0.0016, 0.0018], [-0.232, -0.010, 0.0042, 0.0046], [-0.160, 0.008, 0.0068, 0.0074], [-0.094, 0.006, 0.0095, 0.0115], [-0.045, -0.006, 0.0145, 0.0230], [0.002, -0.013, 0.0178, 0.0345], [0.044, -0.001, 0.0155, 0.0285],
		[0.076, 0.025, 0.0112, 0.0158], [0.104, 0.050, 0.0102, 0.0118], [0.134, 0.060, 0.0132, 0.0165], [0.164, 0.053, 0.0098, 0.0128], [0.196, 0.045, 0.0056, 0.0072], [0.242, 0.037, 0.0050, 0.0066], [0.280, 0.031, 0.0062, 0.0098]]
const LEAFY := [[-0.278, -0.072, 0.0018, 0.0020], [-0.222, -0.034, 0.0046, 0.0050], [-0.158, 0.000, 0.0072, 0.0080], [-0.094, 0.010, 0.0100, 0.0125], [-0.045, 0.000, 0.0150, 0.0250], [0.000, -0.010, 0.0180, 0.0360], [0.040, 0.002, 0.0155, 0.0290],
		[0.070, 0.034, 0.0112, 0.0165], [0.092, 0.066, 0.0100, 0.0120], [0.122, 0.082, 0.0135, 0.0165], [0.152, 0.071, 0.0098, 0.0125], [0.184, 0.058, 0.0056, 0.0070], [0.236, 0.040, 0.0050, 0.0064], [0.278, 0.026, 0.0062, 0.0096]]
const RUBY := [[-0.270, -0.050, 0.0018, 0.0020], [-0.232, -0.046, 0.0042, 0.0046], [-0.166, -0.012, 0.0070, 0.0078], [-0.100, 0.004, 0.0100, 0.0125], [-0.048, 0.004, 0.0150, 0.0230], [0.000, -0.002, 0.0180, 0.0330], [0.042, 0.004, 0.0155, 0.0270],
		[0.076, 0.024, 0.0112, 0.0155], [0.104, 0.044, 0.0104, 0.0122], [0.134, 0.052, 0.0135, 0.0168], [0.164, 0.045, 0.0098, 0.0128], [0.196, 0.037, 0.0056, 0.0072], [0.242, 0.030, 0.0050, 0.0066], [0.280, 0.025, 0.0060, 0.0094]]


## A place on the body: `t` counts along the path, `way` is 0 along the back, 0.5 at the +x side and 1 along the belly.
static func _at(path: Array, sizes: Array, t: float, way: float, off := 0.0) -> Vector3:
	var c := _smooth(path, t)
	var d := (_smooth(path, t + 0.05) - _smooth(path, t - 0.05)).normalized()
	var r := _smooth(sizes, t)
	return c + Vector3(sin(way * PI) * (r.x + off), 0, 0) + d.cross(Vector3.RIGHT) * cos(way * PI) * (r.y + off)


static func _smooth(list: Array, t: float) -> Vector3:
	var m := list.size() - 1
	var x := clampf(t, 0.0, m)
	var i := mini(int(x), m - 1)
	var a: Vector3 = list[i]
	var b: Vector3 = list[i + 1]
	return a.cubic_interpolate(b, list[i - 1] if i > 0 else a * 2.0 - b, list[i + 2] if i + 2 <= m else b * 2.0 - a, x - i)


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var coat := Color(k.coat)
	var under := Color(k.under)
	var bar := Color(k.bar)
	var leafy: bool = k.id == "leafy"
	var ruby: bool = k.id == "ruby"
	var line: Array = LEAFY if leafy else (RUBY if ruby else WEEDY)
	var path := line.map(func(e: Array) -> Vector3: return Vector3(0, e[1], e[0]))
	var sizes := line.map(func(e: Array) -> Vector3: return Vector3(e[2], e[3], e[3]))
	var m := a.kit
	m.glow = PLAIN
	a.joint("body", Vector3(0, 0, -0.02))
	a.joint("head", path[7], "body")
	a.joint("tail_1", path[3], "body")
	a.joint("tail_2", path[2], "tail_1")
	a.joint("tail_3", path[1], "tail_2")
	var hang := func(p: Vector3) -> PackedVector2Array:
		if p.z > -0.03:
			var f := smoothstep(0.048, 0.104, p.z)
			return PackedVector2Array([Vector2(a.names["body"], 1.0 - f), Vector2(a.names["head"], f)])
		var row := ["body", "tail_1", "tail_2", "tail_3"]
		for i in 3:
			var z: float = path[3 - i].z
			if p.z > z - 0.032 or i == 2:
				var f := smoothstep(z + 0.032, z - 0.032, p.z)
				return PackedVector2Array([Vector2(a.names[row[i]], 1.0 - f), Vector2(a.names[row[i + 1]], f)])
		return PackedVector2Array()
	a._from_here(hang)
	# From tail to mouth in one piece, with a faint ridge at every bony ring.
	a.loft(path, sizes, func(u: float, v: float, p: Vector3) -> Color:
		var up := Figure.up_of(u)
		var c := coat.lerp(under, smoothstep(0.1, -0.8, up) * 0.85)
		c = c.darkened(0.12 * float(roundi(v * 58.0) % 2) * smoothstep(0.10, 0.05, p.z))
		if p.z > 0.17:  # The snout: paler, with fine bands.
			c = c.lerp(under, 0.45).lerp(bar if leafy else coat.darkened(0.25), 0.5 * float(roundi(v * 58.0) % 2))
		return c.darkened(0.10 * smoothstep(0.5, 1.0, up)), 10, 44 if leafy else 52, Vector3.RIGHT, 0.5)
	# Bars across the neck and chest.
	var bars := [4.45, 4.95, 5.42, 5.90, 6.40, 6.92, 7.45] if not leafy else [5.3, 5.8, 6.3, 6.8, 7.3, 7.8]
	if ruby:
		bars = [2.5, 3.0, 3.45, 3.85, 4.25, 4.65, 5.05, 5.45, 5.85, 6.25, 6.65, 7.1, 7.6]
	for t: float in bars:
		var broad := (0.13 if not leafy else 0.065) if not ruby else 0.10
		for s: float in [-1.0, 1.0]:
			a.sheet(6, 1, func(u: float, v: float) -> Vector3:
				var w := broad * (0.35 + 0.65 * sin(PI * lerpf(0.08, 0.92, u)))
				return _at(path, sizes, t + (v - 0.5) * 2.0 * w + 0.10 * (u - 0.5), s * lerpf(0.13, 0.80, u), 0.0007), bar)
	# Spots.
	if not leafy and not ruby:
		for each: Array in [[3.3, 0.45], [3.75, 0.26], [3.8, 0.62], [4.20, 0.44], [4.70, 0.30], [4.70, 0.60], [5.18, 0.45], [5.18, 0.74], [5.66, 0.30], [5.66, 0.60], [6.15, 0.44], [6.15, 0.72], [6.66, 0.42], [7.20, 0.50], [7.9, 0.40], [2.8, 0.45], [2.3, 0.45], [1.8, 0.45]]:
			for s: float in [-1.0, 1.0]:
				_dot(a, path, sizes, each[0], s * float(each[1]), 0.0024 if each[0] > 4.0 else 0.0019, Color(k.spot))
	# Snout end, with a small upturned mouth.
	a.on("head")
	m.ball(path[13] + Vector3(0, 0.0015, 0.0035), Vector3(0.0050, 0.0078, 0.0030), coat.darkened(0.45), 8, 5)
	# Eyes, with a short spine over each.
	m.glow = Figure.FACE
	var eye: Vector3 = _at(path, sizes, 9.15, 0.36)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * (eye.x - 0.0035), eye.y, eye.z), Vector3(0.0078, 0.0098, 0.0100), coat.lerp(under, 0.5), 8, 5)
		_spine(a, Vector3(s * 0.0065, eye.y + 0.0085, eye.z - 0.002), Vector3(s * 0.4, 1.0, -0.1), 0.009, 0.0022, coat)
	a.eyes(Vector3(eye.x + 0.0005, eye.y, eye.z), 0.0074, Color(k.eye), Vector3(0.93, 0.10, 0.35), 0.62)
	m.glow = PLAIN
	# The clear little fins that do the work: one each side of the neck, and a long one on the back over the root of the tail.
	var clear := under.lerp(Color("f0e8d4"), 0.45)
	for s: float in [-1.0, 1.0]:
		var root := _at(path, sizes, 8.0, s * 0.5)
		a.joint("fin_l" if s < 0 else "fin_r", root, "head")
		a.sheet(5, 2, func(u: float, v: float) -> Vector3:
			var fan := lerpf(-0.9, 0.9, u)
			return root + Vector3(s * (0.010 * v - 0.001), sin(fan) * lerpf(0.004, 0.017, v), -0.003 - cos(fan) * 0.017 * v), clear)
	a.joint("fin_back", _at(path, sizes, 3.1, 0.0), "tail_1")
	a.sheet(8, 2, func(u: float, v: float) -> Vector3:
		return _at(path, sizes, lerpf(3.72, 2.5, u), 0.0, -0.001) + Vector3(0.0013 * sin(u * 25.0) * v, 0.021 * v * pow(sin(PI * clampf(u * 0.86 + 0.10, 0.0, 1.0)), 0.6), -0.009 * v),
		func(u: float, v: float, _p: Vector3) -> Color: return clear.lerp(coat, 0.35 * float(roundi(u * 8.0) % 2) + 0.2 * (1.0 - v)))
	if ruby:  # The end of its tail curls, and there is nothing on it.
		return
	var green := Color(k.flap)
	var tip := Color(k.flap_tip)
	if leafy:
		_leaves(a, path, sizes, coat, green, tip)
		return
	# A few flaps: on the nape, in pairs on the back and under the belly, and along the tail.
	a.joint("leaf_1", _at(path, sizes, 8.6, 0.0), "head")
	_flap(a, _at(path, sizes, 8.6, 0.0, -0.002), Vector3(0, 1.0, -0.55), 0.046, 0.0085, coat, green, tip)
	a.joint("leaf_2", _at(path, sizes, 5.1, 0.0), "body")
	for s: float in [-1.0, 1.0]:
		_flap(a, _at(path, sizes, 4.75, s * 0.10, -0.002), Vector3(s * 0.32, 1.0, -0.75), 0.056, 0.0095, coat, green, tip)
	a.joint("leaf_3", _at(path, sizes, 4.6, 1.0), "body")
	for s: float in [-1.0, 1.0]:
		_flap(a, _at(path, sizes, 4.35, s * 0.90, -0.002), Vector3(s * 0.28, -1.0, -0.80), 0.060, 0.0105, coat, green, tip)
	a.joint("leaf_4", _at(path, sizes, 2.6, 1.0), "tail_1")
	_flap(a, _at(path, sizes, 2.7, 1.0, -0.002), Vector3(0.05, -1.0, -0.7), 0.044, 0.0085, coat, green, tip)
	a.joint("leaf_5", _at(path, sizes, 1.9, 0.0), "tail_2")
	for s: float in [-1.0, 1.0]:
		_flap(a, _at(path, sizes, 1.95, s * 0.12, -0.001), Vector3(s * 0.35, 1.0, -0.8), 0.045, 0.0082, coat, green, tip)
	a.joint("leaf_6", _at(path, sizes, 1.0, 0.0), "tail_3")
	_flap(a, _at(path, sizes, 1.05, 1.0, -0.001), Vector3(0.0, -1.0, -0.7), 0.036, 0.0070, coat, green, tip)
	_flap(a, _at(path, sizes, 0.45, 0.0, -0.001), Vector3(0.0, 1.0, -0.9), 0.034, 0.0066, coat, green, tip)
	_flap(a, _at(path, sizes, 0.12, 0.0, -0.001), Vector3(0.0, -0.35, -1.0), 0.030, 0.0056, coat, green, tip)


static func _dot(a: Animal, path: Array, sizes: Array, t: float, way: float, size: float, color: Color) -> void:
	var c := _at(path, sizes, t, way, 0.0002)
	var one := (_at(path, sizes, t + 0.05, way) - c).normalized()
	var out := (_at(path, sizes, t, way, 0.01) - c).normalized()
	var two := out.cross(one).normalized()
	a.sheet(7, 1, func(u: float, v: float) -> Vector3: return c + (one * cos(u * TAU) + two * sin(u * TAU)) * size * v + out * 0.0011 * (1.0 - v * 0.8), color)


static func _spine(a: Animal, at: Vector3, out: Vector3, long: float, wide: float, color: Color) -> void:
	var d := out.normalized()
	var s := d.cross(Vector3(0.3, 0.2, 0.9)).normalized()
	var o := s.cross(d)
	a.kit.surf(5, 1, func(u: float, v: float) -> Vector3:
		return at - d * wide + d * (long + wide) * v + (s * cos(u * TAU) + o * sin(u * TAU)) * wide * (1.0 - v * 0.95), color, true)


## A flap of skin: a thin stalk that opens into a paddle, lying in the plane of the body so that it shows from the side.
static func _flap(a: Animal, at: Vector3, way: Vector3, long: float, wide: float, stalk: Color, color: Color, edge: Color) -> void:
	var d := way.normalized()
	var s := d.cross(Vector3.RIGHT).normalized()
	a.sheet(4, 8, func(u: float, v: float) -> Vector3:
		var w := (u - 0.5) * 2.0
		var broad := 0.0022 + (wide - 0.0022) * smoothstep(0.18, 0.62, v) * pow(clampf((1.03 - v) / 0.30, 0.0, 1.0), 0.5)
		return at + d * long * v + s * w * broad + Vector3(0.0022 * sin(v * 9.0) + 0.0016 * absf(w), 0, -long * 0.22 * v * v),
		func(u: float, v: float, _p: Vector3) -> Color: return stalk.lerp(color, smoothstep(0.1, 0.45, v)).lerp(edge, maxf(smoothstep(0.3, 0.5, absf(u - 0.5)) * smoothstep(0.3, 0.6, v), smoothstep(0.85, 1.0, v)) * 0.85))


## A branch of leaves: a stalk with lobes along it on both sides, each a little ragged.
static func _branch(a: Animal, at: Vector3, way: Vector3, long: float, lobes: int, coat: Color, color: Color, edge: Color, lobe := 0.55, wide := 0.0092) -> void:
	var d := way.normalized()
	var s := d.cross(Vector3.RIGHT).normalized().rotated(d, 0.45 if at.z > -0.02 else -0.45)  # Turned a little, to show from the front too.
	var stem := func(v: float) -> Vector3: return at + d * long * v + Vector3(0.003 * sin(v * 5.0), 0, -long * 0.25 * v * v)
	a.sheet(2, 4, func(u: float, v: float) -> Vector3:
		return stem.call(v) + s * (u - 0.5) * 2.0 * lerpf(0.0030, 0.0020, v) + Vector3(0.001 * absf(u - 0.5), 0, 0), coat.lerp(color, 0.5))
	for i in lobes:
		var v0 := lerpf(0.34, 1.0, i / maxf(lobes - 1.0, 1.0))
		var side := 1.0 if i % 2 == 0 else -1.0
		var last := i == lobes - 1
		var from: Vector3 = stem.call(v0 - 0.03)
		var o := (d * (0.75 if not last else 1.0) + s * side * (0.85 if not last else 0.15)).normalized()
		var p := o.cross(s.cross(d)).normalized().rotated(o, 0.35 * side)
		var l := long * lobe * (1.0 if i % 3 != 1 else 0.8)
		a.sheet(2, 5, func(u: float, v: float) -> Vector3:
			var w := (u - 0.5) * 2.0
			var broad := wide * sin(PI * clampf(0.07 + v * 0.93, 0.0, 1.0)) * (1.0 if (roundi(v * 5.0) + (1 if w > 0.0 else 0)) % 2 == 0 else 0.76)
			return from + o * l * v + p * w * broad + Vector3((0.004 * sin(v * 3.0) - 0.0025 * absf(w)) * side, 0, -l * 0.20 * v * v),
			func(u: float, v: float, _p: Vector3) -> Color: return color.lerp(coat.lightened(0.12), 0.45 * (1.0 - absf(u - 0.5) * 2.0)).lerp(edge, smoothstep(0.55, 1.0, v) * 0.75))


static func _leaves(a: Animal, path: Array, sizes: Array, coat: Color, green: Color, tip: Color) -> void:
	a.joint("leaf_1", _at(path, sizes, 8.8, 0.0), "head")
	for s: float in [-1.0, 1.0]:
		_branch(a, _at(path, sizes, 8.8, s * 0.12, -0.002), Vector3(s * 0.45, 1.0, -0.35), 0.062, 4, coat, green, tip)
	_flap(a, _at(path, sizes, 9.6, 1.0, -0.002), Vector3(0, -1.0, -0.3), 0.026, 0.0050, coat, green, tip)
	a.joint("leaf_2", _at(path, sizes, 5.4, 0.0), "body")
	_branch(a, _at(path, sizes, 5.6, 0.0, -0.002), Vector3(0.22, 1.0, -0.35), 0.094, 6, coat, green, tip, 0.48, 0.0100)
	_branch(a, _at(path, sizes, 4.2, 0.0, -0.002), Vector3(-0.35, 1.0, -0.75), 0.070, 5, coat, green, tip)
	a.joint("leaf_3", _at(path, sizes, 5.0, 1.0), "body")
	_branch(a, _at(path, sizes, 6.3, 1.0, -0.002), Vector3(0.30, -1.0, 0.10), 0.064, 4, coat, green, tip)
	_branch(a, _at(path, sizes, 4.6, 1.0, -0.002), Vector3(-0.25, -1.0, -0.55), 0.094, 6, coat, green, tip, 0.48, 0.0100)
	a.joint("leaf_4", _at(path, sizes, 2.6, 1.0), "tail_1")
	_branch(a, _at(path, sizes, 2.6, 1.0, -0.002), Vector3(0.12, -1.0, -0.45), 0.066, 4, coat, green, tip)
	a.joint("leaf_5", _at(path, sizes, 1.8, 0.0), "tail_2")
	_branch(a, _at(path, sizes, 1.95, 0.0, -0.002), Vector3(-0.10, 1.0, -0.60), 0.076, 5, coat, green, tip)
	a.joint("leaf_6", _at(path, sizes, 0.9, 0.0), "tail_3")
	_branch(a, _at(path, sizes, 1.0, 1.0, -0.001), Vector3(0.0, -1.0, -0.30), 0.050, 3, coat, green, tip)
	_branch(a, _at(path, sizes, 0.30, 0.0, -0.001), Vector3(0.0, 0.35, -1.0), 0.046, 3, coat, green, tip)
	a.on("body")  # Long thorns down its sides.
	for t: float in [4.1, 4.9, 5.7, 6.5]:
		for s: float in [-1.0, 1.0]:
			_spine(a, _at(path, sizes, t, s * 0.62), Vector3(s, -0.35, -0.25), 0.011, 0.0022, coat)


## The fins whirr, and the flaps trail behind whatever the body does.
static func _drift(a: Animal, hard: float, much := 1.0) -> void:
	var c := a.clock
	a.tilt("fin_back", Vector3(0, 0, (0.14 + 0.12 * hard) * sin(c * 31.0)))
	for s: float in [-1.0, 1.0]:
		a.tilt("fin_l" if s < 0 else "fin_r", Vector3(0, s * (0.15 + (0.16 + 0.16 * hard) * sin(c * 27.0 + s)), 0))
	for i in range(1, 7):
		var under := -1.0 if i in [3, 4] else 1.0
		a.tilt("leaf_%d" % i, Vector3(under * (-0.10 * hard + 0.11 * much * sin(c * 1.15 - i * 0.8)), 0.05 * sin(c * 0.8 + i), 0.12 * much * sin(c * 0.95 - i * 1.1)))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("whole", 1.0)))  # How big it is beside the other kinds.
	var c := a.clock
	match what:
		"habit":  # Rocks to and fro with the water, as weed does.
			var k := smoothstep(0.0, 1.0, t)
			var rock := sin(t * 1.45)
			_drift(a, 0.0, 1.6)
			a.slide("all", Vector3(0.022 * rock * k, 0.005 * sin(t * 2.9), 0.018 * sin(t * 0.73) * k))
			a.tilt("all", Vector3(0.10 * sin(t * 1.45 - 0.6) * k, 0.10 * sin(t * 0.73) * k, -0.30 * rock * k))
			a.tilt("head", Vector3(0.07 * sin(t * 1.45 - 1.0) * k, 0, 0))
			a.curl("tail", Vector3(0.22 * sin(t * 1.45 - 1.2) * k, 0.16 * sin(t * 1.45 - 1.4) * k, 0))
		"gentle":  # Two short bobs, then a slow turn to show its side.
			var bob := sin(PI * clampf((t - 0.15) / 0.55, 0.0, 1.0)) + sin(PI * clampf((t - 0.80) / 0.55, 0.0, 1.0))
			var side := smoothstep(1.3, 2.3, t) * smoothstep(3.7, 2.9, t)
			_drift(a, 0.6)
			a.slide("all", Vector3(0, 0.022 * bob, 0))
			a.tilt("all", Vector3(0.10 * bob, 1.15 * side, 0.10 * side))
			a.tilt("head", Vector3(0.20 * bob, -0.22 * side, 0))
			a.curl("tail", Vector3(0.15 * bob, 0.20 * side, 0))
		"sleep":
			a.shut = true
			_drift(a, 0.0, 0.5)
			a.slide("all", Vector3(0, -0.012, 0))
			a.tilt("all", Vector3(0.10, 0, 0.03 * sin(c * 0.6)))
			a.tilt("head", Vector3(0.16, 0, 0))
			a.curl("tail", Vector3(-0.15, 0.06 * sin(c * 0.5), 0))
		_:  # Only the fins work. The body stays as stiff as a stick.
			var hard := clampf(a.pace / float(ABOUT.speed), 0.0, 1.0)
			_drift(a, 0.35 + 0.65 * hard)
			a.slide("all", Vector3(0, 0.008 * sin(c * 0.9), 0))
			a.tilt("all", Vector3(0.03 * sin(c * 0.7) - clampf(a.climb, -0.3, 0.3) * 0.7, 0, 0.04 * sin(c * 0.6)))
			a.curl("tail", Vector3(0.07 * sin(c * 0.7 - 1.0), 0.09 * sin(c * 0.6 - 0.8), 0))
			if what == "wary":
				a.watch("head", 0.5, 0.35)
			elif hard < 0.3:
				a.glance("head", 0.16, 3.6, 0.05)
				a.watch("head", 0.35 * a.ease_, 0.35)
