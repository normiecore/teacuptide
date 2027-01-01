extends RefCounted
## Puffers and boxfish: big eyes, a small round mouth, and little fins that do all the work. The porcupine fish and the toby swell
## up when they like. The boxfish and the cowfish live in a hard case and can't, so they turn on the spot instead.

const KINDS := [
	{"id": "porcupine", "name": "Porcupine", "coat": "b39a7a", "under": "ece4d4", "mark": "4a3c38", "fin": "cdb98e", "eye": "d0bd74", "swells": true},
	{"id": "toby", "name": "Saddled toby", "whole": 0.66, "coat": "e6dcc8", "under": "f0eadc", "mark": "4a382f", "fin": "d9b25c", "eye": "c9a24e", "swells": true},
	{"id": "boxfish", "name": "Yellow boxfish", "whole": 0.84, "coat": "d6bb64", "under": "dcc676", "mark": "2c262a", "fin": "e0cc84", "eye": "e2cc7c"},
	{"id": "cowfish", "name": "Ornate cowfish", "whole": 0.80, "coat": "c69f60", "under": "cfa364", "mark": "5a7fa8", "fin": "d6a868", "eye": "e0b050"},
]
const ABOUT := {"size": 0.26, "speed": 0.16, "gait": "swim", "swims": true, "hidden": ["spines"], "reach": 0.25}
const PLAIN := -2.51  ## For kit.glow: no clay specks, which are as big as its eyes.

## From the root of the tail to the mouth: z, middle, half width, up, down. Then how square it is: 1 is round.
const SHAPES := {
	"porcupine": [[[-0.088, 0.004, 0.0085, 0.0100, 0.0100], [-0.060, 0.004, 0.0200, 0.0200, 0.0200], [-0.026, 0.002, 0.0365, 0.0340, 0.0350], [0.014, 0.001, 0.0455, 0.0410, 0.0420], [0.050, 0.001, 0.0465, 0.0400, 0.0390], [0.082, -0.002, 0.0380, 0.0300, 0.0290], [0.102, -0.006, 0.0190, 0.0165, 0.0150]], 1.0],
	"toby": [[[-0.088, 0.003, 0.0060, 0.0130, 0.0120], [-0.058, 0.003, 0.0125, 0.0200, 0.0200], [-0.022, 0.001, 0.0225, 0.0330, 0.0340], [0.014, 0.000, 0.0275, 0.0390, 0.0410], [0.048, -0.001, 0.0265, 0.0340, 0.0350], [0.080, -0.004, 0.0165, 0.0200, 0.0200], [0.106, -0.007, 0.0080, 0.0095, 0.0085]], 1.0],
	"boxfish": [[[-0.086, 0.002, 0.0090, 0.0110, 0.0110], [-0.064, 0.002, 0.0150, 0.0170, 0.0170], [-0.047, 0.002, 0.0385, 0.0410, 0.0420], [-0.010, 0.002, 0.0440, 0.0470, 0.0455], [0.030, 0.002, 0.0440, 0.0465, 0.0450], [0.066, 0.000, 0.0390, 0.0390, 0.0370], [0.084, -0.007, 0.0170, 0.0150, 0.0145]], 0.50],
	"cowfish": [[[-0.088, 0.003, 0.0070, 0.0115, 0.0110], [-0.064, 0.003, 0.0125, 0.0165, 0.0160], [-0.040, 0.002, 0.0300, 0.0370, 0.0390], [-0.004, 0.001, 0.0370, 0.0485, 0.0500], [0.036, 0.001, 0.0350, 0.0465, 0.0470], [0.070, -0.005, 0.0240, 0.0290, 0.0330], [0.096, -0.014, 0.0110, 0.0125, 0.0120]], 0.72],
}


static func _smooth(list: Array, t: float) -> Vector3:
	var m := list.size() - 1
	var x := clampf(t, 0.0, m)
	var i := mini(int(x), m - 1)
	var a: Vector3 = list[i]
	var b: Vector3 = list[i + 1]
	return a.cubic_interpolate(b, list[i - 1] if i > 0 else a * 2.0 - b, list[i + 2] if i + 2 <= m else b * 2.0 - a, x - i)


## A place on the skin: `t` counts along the shape, `way` is 0 along the back, 0.5 at the +x side and 1 along the belly.
static func _at(s: Dictionary, t: float, way: float, off := 0.0) -> Vector3:
	var r := _smooth(s.sizes, t)
	var x := sin(way * PI)
	var y := cos(way * PI)
	return _smooth(s.path, t) + Vector3(signf(x) * pow(absf(x), s.square) * (r.x + off), signf(y) * pow(absf(y), s.square) * ((r.y if y > 0.0 else r.z) + off), 0)


## Which way the skin faces there.
static func _out(s: Dictionary, t: float, way: float) -> Vector3:
	var along := _at(s, t + 0.04, way) - _at(s, t - 0.04, way)
	var round_ := _at(s, t, way + 0.02) - _at(s, t, way - 0.02)
	return along.cross(round_).normalized()


## The whole body, from the root of the tail to the lips, rounded off in front.
static func _hull(a: Animal, s: Dictionary, nu: int, nv: int, color: Callable) -> void:
	var m: int = s.path.size() - 1
	a.kit.surf(nu, nv + 2, func(u: float, v: float) -> Vector3:
		var row := roundi(v * (nv + 2))
		var t := minf(float(row) / nv, 1.0) * m
		var p := _at(s, t, u * 2.0 - 1.0)
		if row == 0:  # Closed, under the root of the tail fin.
			p = _smooth(s.path, 0.0).lerp(p, 0.30) - Vector3(0, 0, 0.004)
		if row > nv:
			p = _smooth(s.path, m).lerp(p, 0.72 if row == nv + 1 else 0.02) + Vector3(0, 0, 0.0055 if row == nv + 1 else 0.007)
		return p, func(u: float, v: float, p: Vector3) -> Color: return color.call(cos((u * 2.0 - 1.0) * PI), v * (nv + 2) / nv * m, p), true)


## A round mark on the skin.
static func _dot(a: Animal, s: Dictionary, t: float, way: float, size: float, color: Color, sides := 7) -> void:
	var c := _at(s, t, way)
	var out := _out(s, t, way)
	var one := out.cross(Vector3(0.3, 0.8, 0.1)).normalized()
	var two := out.cross(one)
	a.kit.surf(sides, 1, func(u: float, v: float) -> Vector3: return c + (one * cos(u * TAU) + two * sin(u * TAU)) * size * v + out * 0.0011 * (1.0 - v * 0.65), color, true, false)


## A line on the skin through places given as (t, way).
static func _line(a: Animal, s: Dictionary, places: Array, wide: float, color: Color, steps := 0) -> void:
	var row := places.map(func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, 0))
	var n := steps if steps > 0 else (places.size() - 1) * 3
	a.sheet(2, n, func(u: float, v: float) -> Vector3:
		var x := v * (places.size() - 1)
		var p := _smooth(row, x)
		var c := _at(s, p.x, p.y)
		var q := _smooth(row, minf(x + 0.05, places.size() - 1.0))
		var b := _smooth(row, maxf(x - 0.05, 0.0))
		var out := _out(s, p.x, p.y)
		var side := (_at(s, q.x, q.y) - _at(s, b.x, b.y)).cross(out).normalized()
		return c + side * (u - 0.5) * 2.0 * wide * minf(1.0, 0.35 + 4.0 * minf(v, 1.0 - v)) + out * (0.0012 - 0.0016 * absf(u - 0.5)), color)


static func _spike(a: Animal, at: Vector3, out: Vector3, long: float, wide: float, color: Color, tip: Color, bend := Vector3.ZERO, sides := 4) -> void:
	var d := out.normalized()
	var s := d.cross(Vector3(0.31, 0.22, 0.91)).normalized()
	var o := s.cross(d)
	var rows := 1 if bend == Vector3.ZERO else 3
	a.kit.surf(sides, rows, func(u: float, v: float) -> Vector3:
		return at + d * (long * v - wide * 0.8) + bend * v * v + (s * cos(u * TAU) + o * sin(u * TAU)) * wide * (1.0 - v * 0.95), func(_u: float, v: float, _p: Vector3) -> Color: return color.lerp(tip, v), true)


## A round fan of a fin. `from` is its root, `way` the middle of it and `across` the way it spreads.
static func _fan(a: Animal, from: Vector3, way: Vector3, across: Vector3, long: float, spread: float, root: float, color: Color, edge: Color, line_ := 0.35, bow := Vector3.ZERO) -> void:
	a.sheet(10, 3, func(u: float, v: float) -> Vector3:
		var f := lerpf(-spread, spread, u)
		return from + across * (u - 0.5) * 2.0 * root + (way * cos(f) + across * sin(f)) * long * (v - 0.10) * (1.0 - 0.26 * pow(absf(u - 0.5) * 2.0, 3.0)) + bow * v * v,
		func(u: float, v: float, _p: Vector3) -> Color: return color.darkened(line_ * 0.4 * (roundi(u * 10.0) % 2)).lerp(edge, smoothstep(0.60, 1.0, v)))


## How much of the swelling a place takes: all of it in the middle, and none at the face and the tail.
static func _swells(p: Vector3) -> float:
	return smoothstep(-0.080, -0.030, p.z) * smoothstep(0.096, 0.040, p.z)


const FULL := {"porcupine": Vector3(1.72, 1.86, 1.12), "toby": Vector3(1.75, 1.42, 1.04)}


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var coat := Color(k.coat)
	var under := Color(k.under)
	var mark := Color(k.mark)
	var fin := Color(k.fin)
	var shape: Array = SHAPES[k.id]
	var s := {"path": shape[0].map(func(e: Array) -> Vector3: return Vector3(0, e[1], e[0])), "sizes": shape[0].map(func(e: Array) -> Vector3: return Vector3(e[2], e[3], e[4])), "square": shape[1]}
	var m := a.kit
	m.glow = PLAIN
	a.joint("body")
	var middle := Vector3(0, 0, 0.008)
	a.joint("skin", middle, "body")
	var hang := func(p: Vector3) -> PackedVector2Array:
		var w := _swells(p) if k.has("swells") else 0.0
		return PackedVector2Array([Vector2(a.names["body"], 1.0 - w), Vector2(a.names["skin"], w)])
	a._from_here(hang)
	match k.id:
		"porcupine": _porcupine(a, s, coat, under, mark, hang)
		"toby": _toby(a, s, coat, under, mark)
		"boxfish": _boxfish(a, s, coat, under, mark)
		"cowfish": _cowfish(a, s, coat, under, mark)
	# A small round mouth with thick lips and a glint of beak.
	a.on("body")
	m.glow = Figure.FACE
	var lip: Vector3 = s.path[6] + Vector3(0, 0, 0.004)
	var gape: float = {"porcupine": 0.0135, "toby": 0.0068, "boxfish": 0.0100, "cowfish": 0.0085}[k.id]
	var lips: Color = {"porcupine": coat.lerp(under, 0.5), "toby": Color("d8ae6a"), "boxfish": coat.lightened(0.1), "cowfish": Color("d9a45c")}[k.id]
	m.ball(lip, Vector3(gape * 1.12, gape, gape * 0.95), lips, 9, 5)
	m.ball(lip + Vector3(0, -0.0003, gape * 0.56), Vector3(gape * 0.68, gape * 0.36, gape * 0.50), Color("6f4c42"), 8, 4)
	m.ball(lip + Vector3(0, gape * 0.20, gape * 0.66), Vector3(gape * 0.42, gape * 0.18, gape * 0.38), Color("efe8d8"), 6, 4)
	# Eyes, set high and wide, in a raised rim.
	var spot: Array = {"porcupine": [4.72, 0.33, 0.0150], "toby": [4.52, 0.31, 0.0118], "boxfish": [4.62, 0.27, 0.0125], "cowfish": [4.55, 0.27, 0.0122]}[k.id]
	var eye := _at(s, spot[0], spot[1])
	var look := (_out(s, spot[0], spot[1]) + Vector3(0.7, 0.05, 0.35)).normalized()
	var size: float = spot[2]
	eye -= look * size * 0.42
	for e: float in [-1.0, 1.0]:
		m.ball((eye - look * size * 0.50) * Vector3(e, 1, 1), size * 1.16, coat.lerp(mark, 0.18) if k.id != "cowfish" else coat, 9, 5)
	a.joint("eyes", Vector3(0, eye.y, eye.z), "body")
	for e: float in [-1.0, 1.0]:  # A gold ring round a wide dark pupil that lies flush.
		m.xf = Transform3D(Basis.looking_at(-look * Vector3(e, 1, 1)), eye * Vector3(e, 1, 1))
		m.ball(Vector3.ZERO, size, Color(k.eye), 9, 5)
		m.ball(Vector3(0, 0, size * 0.72), Vector3(size * 0.60, size * 0.60, size * 0.36), Figure.DARK, 9, 5)
		m.ball(Vector3(-0.16 * e, 0.27, 1.00) * size, size * 0.17, Figure.GLINT, 4, 3)
		m.xf = Transform3D.IDENTITY
	a.on("body")
	m.glow = PLAIN
	# Fins: two at the sides, one above and one below at the back, and the tail.
	var edge := fin.lerp(Color("f4ecd8"), 0.35) if k.id != "cowfish" else mark
	var side: Vector3 = _at(s, 3.55 if k.id != "boxfish" else 3.6, 0.58)
	for e: float in [-1.0, 1.0]:
		var root := side * Vector3(e, 1, 1)
		a.joint("fin_l" if e < 0 else "fin_r", root, "body")
		_fan(a, root, Vector3(e * 0.62, 0.02, -0.78).normalized(), Vector3(0, 1, 0), 0.034, 0.82, 0.006, fin, edge)
	var up: Vector3 = _at(s, 0.75 if k.id != "boxfish" else 0.95, 0.0)
	a.joint("fin_top", up, "body")
	_fan(a, up, Vector3(0, 0.80, -0.60), Vector3(0, 0.60, 0.80), 0.030, 0.62, 0.007, fin, edge, 0.35, Vector3(0.002, 0, 0))
	var down: Vector3 = _at(s, 0.70 if k.id != "boxfish" else 0.92, 1.0)
	a.joint("fin_low", down, "body")
	_fan(a, down, Vector3(0, -0.80, -0.60), Vector3(0, -0.60, 0.80), 0.027, 0.60, 0.006, fin, edge, 0.35, Vector3(0.002, 0, 0))
	var end: Vector3 = s.path[0]
	a.joint("tail_1", end + Vector3(0, 0, 0.012), "body")
	_fan(a, end + Vector3(0, 0, 0.006), Vector3(0, 0, -1), Vector3(0, 1, 0), 0.052, 0.46, 0.010, fin, edge, 0.35, Vector3(0.003, 0, 0))
	if k.id == "toby":  # Dark edges to the tail.
		for e: float in [-1.0, 1.0]:
			m.tube([end + Vector3(0, e * 0.0105, 0.008), end + Vector3(0.001, e * 0.0180, -0.010), end + Vector3(0.002, e * 0.0238, -0.026)], [0.0034, 0.0028, 0.0014], mark, 5, 4)
	if k.id == "cowfish":  # Blue lines fanning over the tail.
		for i in 5:
			var f := lerpf(-0.34, 0.34, i / 4.0)
			m.tube([end + Vector3(0.0004, sin(f) * 0.018, -0.006), end + Vector3(0.0018, sin(f) * 0.036, -0.024), end + Vector3(0.0030, sin(f) * 0.050, -0.040)], [0.0014, 0.0017, 0.0008], mark, 4, 3)


static func _porcupine(a: Animal, s: Dictionary, coat: Color, under: Color, mark: Color, hang: Callable) -> void:
	_hull(a, s, 18, 20, func(up: float, t: float, p: Vector3) -> Color:
		var c := under.lerp(coat, smoothstep(-0.45, 0.10, up))
		var n := sin(p.z * 74.0 + 0.6) * smoothstep(0.2, 0.8, up)  # Broad dusky patches over the back.
		c = c.lerp(mark.lerp(coat, 0.25), 0.85 * smoothstep(0.35, 0.8, n))
		return c.lerp(mark.lerp(coat, 0.35), 0.5 * smoothstep(0.42, 0.15, absf(t - 4.72)) * smoothstep(-0.2, 0.2, up)))  # A band through the eye.
	# Spots, and spines lying flat.
	var small := Color("e8dcc4")
	for i in 9:
		for j in 8:
			var t := lerpf(1.1, 5.0, i / 8.0)
			var way := (j + 0.5 * (i % 2) + 0.25) / 8.0 * 2.0 - 1.0
			if absf(way) < 0.62:
				_dot(a, s, t + 0.22, way + 0.04 * sin(i * 5.0 + j), 0.0028 + 0.0007 * sin(i * 3.0 + j * 2.0), mark, 6)
			if not (t > 4.0 and absf(way) > 0.2 and absf(way) < 0.55):
				var out := _out(s, t, way)
				_spike(a, _at(s, t, way), out * 0.42 + Vector3(0, 0, -1), 0.0150, 0.0021, coat.lerp(small, 0.4), small, Vector3.ZERO, 3)
	# The same spines standing up, where they will be when it has swelled.
	a.joint("spines", Vector3(0, 0, 0.008), "body")
	var full: Vector3 = FULL.porcupine
	var fill := func(p: Vector3) -> Vector3:
		var c := Vector3(0, 0, 0.008)
		return p.lerp(c + (p - c) * full, _swells(p))
	for i in 8:
		var n: int = [7, 10, 12, 12, 12, 12, 10, 6][i]
		for j in n:
			var t := lerpf(1.25, 5.15, i / 7.0)
			var way := (j + 0.5 * (i % 2) + 0.25) / n * 2.0 - 1.0
			if t > 4.2 and absf(way) > 0.12 and absf(way) < 0.55:
				continue
			var at: Vector3 = fill.call(_at(s, t, way))
			var out := ((fill.call(_at(s, t + 0.06, way)) - fill.call(_at(s, t - 0.06, way))) as Vector3).cross(fill.call(_at(s, t, way + 0.03)) - fill.call(_at(s, t, way - 0.03))).normalized()
			_spike(a, at, out, 0.021, 0.0025, coat.lerp(small, 0.5), small)
	a._from_here(hang)


static func _toby(a: Animal, s: Dictionary, coat: Color, under: Color, mark: Color) -> void:
	# Four dark saddles. The middle two run down on to the belly.
	_hull(a, s, 20, 34, func(up: float, t: float, _p: Vector3) -> Color:
		var c := under.lerp(coat, smoothstep(-0.5, 0.3, up))
		c = c.lerp(Color("d8ae6a"), 0.7 * smoothstep(4.9, 5.7, t))
		var dark := 0.0
		for each: Array in [[0.62, 0.30, 0.05], [1.72, 0.36, -0.62], [2.92, 0.36, -0.55], [4.55, 0.42, 0.62]]:
			var low: float = each[2]
			var broad: float = each[1] * lerpf(0.45, 1.0, smoothstep(low - 0.2, 0.8, up))
			dark = maxf(dark, smoothstep(broad + 0.13, broad - 0.10, absf(t - float(each[0]))) * smoothstep(low - 0.25, low + 0.25, up))
		return c.lerp(mark, dark * 0.95))
	var spot := Color("a87446")
	for each: Array in [[2.32, 0.42], [2.30, 0.62], [2.34, 0.80], [3.55, 0.40], [3.42, 0.52], [3.62, 0.60], [3.40, 0.68], [3.70, 0.76], [3.36, 0.84], [3.95, 0.50], [4.02, 0.68], [4.05, 0.84], [2.72, 0.82], [2.62, 0.90], [1.18, 0.45], [1.16, 0.65], [1.30, 0.82], [0.80, 0.70], [0.40, 0.58], [1.95, 0.88], [4.40, 0.60], [4.42, 0.78], [4.85, 0.56], [5.15, 0.44], [2.36, 0.24], [3.62, 0.24]]:
		for e: float in [-1.0, 1.0]:
			_dot(a, s, each[0], e * float(each[1]), 0.0022, spot, 6)
	var blue := Color("5a94b8")
	for e: float in [-1.0, 1.0]:  # Fine blue lines round the eye.
		for way: Vector2 in [Vector2(-0.85, 0.10), Vector2(-0.70, 0.42), Vector2(0.62, 0.40), Vector2(0.80, 0.12), Vector2(-0.05, 0.60)]:
			var from := Vector2(4.52, 0.31) + way * Vector2(0.52, 0.32)
			_line(a, s, [Vector2(from.x, from.y * e), Vector2(from.x + way.x * 0.32, (from.y + way.y * 0.16) * e)], 0.0009, blue, 2)


static func _boxfish(a: Animal, s: Dictionary, coat: Color, under: Color, mark: Color) -> void:
	_hull(a, s, 24, 26, func(up: float, t: float, _p: Vector3) -> Color:
		return under.lerp(coat, smoothstep(-0.6, 0.2, up)).lightened(0.10 * smoothstep(1.2, 0.3, t)))
	# Black dots, evenly over every face.
	for e: float in [-1.0, 1.0]:
		for i in 6:
			for j in 4:
				var t := lerpf(1.95, 4.95, i / 5.0) + (0.26 if j % 2 == 0 else 0.0)
				var way: float = [0.335, 0.455, 0.560, 0.675][j]
				if t > 4.1 and j < 2:
					continue
				_dot(a, s, minf(t, 5.0), e * way, 0.0036 if j % 2 == 0 else 0.0030, mark, 7)
		for i in 5:
			_dot(a, s, lerpf(2.15, 4.75, i / 4.0), e * 0.125, 0.0035, mark, 7)
			_dot(a, s, lerpf(2.15, 4.75, i / 4.0), e * 0.875, 0.0030, mark, 7)
		_dot(a, s, 0.9, e * 0.5, 0.0028, mark, 6)
		_dot(a, s, 5.42, e * 0.40, 0.0026, mark, 6)
		_dot(a, s, 5.42, e * 0.66, 0.0026, mark, 6)
	for i in 4:
		_dot(a, s, lerpf(2.5, 5.05, i / 3.0), 0.0, 0.0032, mark, 7)


static func _cowfish(a: Animal, s: Dictionary, coat: Color, under: Color, mark: Color) -> void:
	var orange := Color("c08250")
	_hull(a, s, 18, 20, func(up: float, t: float, _p: Vector3) -> Color:
		var c := under.lerp(coat, smoothstep(-0.5, 0.2, up))
		c = c.lerp(orange, 0.55 * smoothstep(-0.55, -0.85, up))
		return c.lerp(orange, 0.35 * smoothstep(5.0, 5.7, t)))
	for e: float in [-1.0, 1.0]:  # Blue lines, waving along its sides and slanting over its snout.
		for each: Array in [[0.40, 1.55, 3.95, 0.0], [0.485, 1.50, 4.15, 1.0], [0.575, 1.45, 4.20, 2.0], [0.675, 1.55, 4.35, 3.0], [0.775, 1.70, 4.30, 4.0]]:
			var row := []
			for i in 7:
				var x := i / 6.0
				row.append(Vector2(lerpf(each[1], each[2], x), (float(each[0]) + 0.014 * sin(x * 14.0 + float(each[3]))) * e))
			_line(a, s, row, 0.0019, mark, 10)
		for each: Array in [[Vector2(5.05, 0.20), Vector2(5.30, 0.42), Vector2(5.22, 0.66)], [Vector2(5.45, 0.16), Vector2(5.66, 0.42), Vector2(5.60, 0.70)], [Vector2(4.88, 0.46), Vector2(4.80, 0.60), Vector2(4.62, 0.74)]]:
			_line(a, s, each.map(func(p: Vector2) -> Vector2: return Vector2(p.x, p.y * e)), 0.0018, mark, 6)
		for each: Vector2 in [Vector2(2.1, 0.27), Vector2(2.6, 0.24), Vector2(3.1, 0.28), Vector2(3.6, 0.23), Vector2(2.35, 0.15), Vector2(2.9, 0.13), Vector2(3.5, 0.12), Vector2(4.05, 0.13), Vector2(0.9, 0.35), Vector2(0.8, 0.65), Vector2(1.2, 0.5)]:
			_dot(a, s, each.x, each.y * e, 0.0025, mark, 7)
		# Horns over the eyes, and thorns along the ridges, all swept back.
		for each: Array in [[4.22, 0.20, 0.024, 0.0050, 0.9], [2.75, 0.20, 0.018, 0.0045, 0.8], [3.0, 0.52, 0.015, 0.0042, 0.3], [1.95, 0.55, 0.013, 0.0038, 0.1], [3.85, 0.80, 0.017, 0.0044, -0.7], [2.30, 0.80, 0.015, 0.0042, -0.7]]:
			var at := _at(s, each[0], e * float(each[1]))
			_spike(a, at, Vector3(e * 0.55, each[4], -0.15), each[2], each[3], coat, orange.darkened(0.15), Vector3(0, 0, -float(each[2]) * 0.55), 5)


## Small fins, whirring. The tail only steers.
static func _whirr(a: Animal, hard: float) -> void:
	var c := a.clock
	for e: float in [-1.0, 1.0]:
		a.tilt("fin_l" if e < 0 else "fin_r", Vector3(0.10 * sin(c * 23.0 + 1.2), e * (-0.08 + (0.22 + 0.16 * hard) * sin(c * 23.0 + (0.6 if e > 0 else 0.0))), 0))
	a.tilt("fin_top", Vector3(0, 0, (0.18 + 0.16 * hard) * sin(c * 15.0)))
	a.tilt("fin_low", Vector3(0, 0, (0.18 + 0.16 * hard) * sin(c * 15.0 + 0.5)))
	a.tilt("tail_1", Vector3(0, (0.08 + 0.05 * hard) * sin(c * 2.1), 0))


static func _puff(a: Animal, k: float) -> void:
	if KINDS[a.kind].has("swells"):
		a.swell("skin", Vector3.ONE.lerp(FULL[KINDS[a.kind].id], k))
		var round_: bool = KINDS[a.kind].id == "porcupine"
		a.swell("eyes", Vector3(1.0 + (0.22 if round_ else 0.36) * k, 1.0, 1.0))  # The face goes out with the rest, and the side fins too.
		for e: float in [-1.0, 1.0]:
			a.slide("fin_l" if e < 0 else "fin_r", Vector3(e * (0.030 if round_ else 0.019) * k, 0, 0))
		if k > 0.02:
			a.show_part("spines", k * k)


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("whole", 1.0)))  # How big it is beside the other kinds.
	var c := a.clock
	var soft: bool = KINDS[a.kind].has("swells")
	match what:
		"habit":
			var part := fposmod(t, 9.0)
			if soft:  # Gulps itself up as round as a ball, floats a while, and goes down again.
				var gulp := part * 1.1
				var up := clampf((floorf(gulp / 0.42) + smoothstep(0.0, 0.7, fposmod(gulp / 0.42, 1.0))) / 4.0, 0.0, 1.0)
				var k := up * smoothstep(8.4, 6.6, part)
				_whirr(a, 0.3 + 0.7 * k)
				_puff(a, k * (1.0 + 0.012 * sin(c * 2.0)))
				a.slide("all", Vector3(0, 0.022 * k + 0.008 * sin(c * 1.3) * k, 0))
				a.tilt("all", Vector3(-0.10 * k + 0.05 * sin(c * 0.9) * k, 0.12 * sin(c * 0.7) * k, 0.16 * sin(c * 1.1) * k))
			else:  # Hangs where it is and turns right round on the spot, one way and then the other.
				var once := smoothstep(0.3, 3.9, part) - smoothstep(4.7, 8.3, part)
				_whirr(a, 1.0)
				a.slide("all", Vector3(0, 0.010 * sin(c * 1.5), 0))
				a.tilt("all", Vector3(0.10 * sin(part * 1.4), TAU * once, 0.05 * sin(c * 1.2)))
				a.tilt("tail_1", Vector3(0, 0.45 * sin(part / 9.0 * TAU), 0))
		"gentle":  # Comes up, and looks at you with one eye and then with the other.
			var k := Animal.during(t, 0.0, 3.7, 0.7)
			var one := smoothstep(0.4, 1.0, t) * smoothstep(2.1, 1.6, t) - smoothstep(1.7, 2.3, t) * smoothstep(3.7, 3.0, t)
			_whirr(a, 0.7)
			_puff(a, 0.0)
			a.slide("all", Vector3(0, 0.045 * k, 0.015 * k))
			a.tilt("all", Vector3(-0.30 * k, 0.85 * one, -0.22 * one))
			a.tilt("tail_1", Vector3(0, -0.35 * one, 0))
		"sleep":
			a.shut = true
			_puff(a, 0.03 + 0.03 * sin(c * 1.1))
			a.slide("all", Vector3(0, -0.012 + 0.004 * sin(c * 0.8), 0))
			a.tilt("all", Vector3(0.06, 0, 0.05))
			a.tilt("tail_1", Vector3(0, 0.45, 0))
			for e: float in [-1.0, 1.0]:
				a.tilt("fin_l" if e < 0 else "fin_r", Vector3(0, e * (0.25 + 0.05 * sin(c * 1.4)), 0))
		"wary":
			_whirr(a, 1.0)
			_puff(a, 0.12)
			a.slide("all", Vector3(0, 0, -0.018))
			a.watch("body", 0.7, 0.8)
		_:
			var hard := clampf(a.pace / float(ABOUT.speed), 0.0, 1.0)
			_whirr(a, 0.2 + 0.8 * hard)
			_puff(a, 0.0)
			a.slide("all", Vector3(0, 0.007 * sin(c * 1.4), 0))
			a.tilt("all", Vector3(0.03 * sin(c * 1.1) - clampf(a.climb, -0.4, 0.4) * 0.7, 0, 0.05 * sin(c * 1.7)))
			if hard < 0.3:
				a.glance("body", 0.35, 3.0, 0.08)
				a.watch("body", 0.5 * a.ease_, 0.9)
			else:
				a.tilt("body", Vector3(0, 0.05 * sin(c * 2.1 + 1.0), 0))
