extends RefCounted
## An ocean sunfish: a great flat disc that seems to stop short, with a tall fin on top, another below, and a soft scalloped
## rudder where a tail should be. It rows with the two tall fins together, both to one side and then both to the other.
## `lump` is the bump over the eyes and under the chin of the southern kind. `lobes` is how far the rudder's edge goes in and out.

const KINDS := [
	{"id": "silver", "name": "Silver-grey", "back": "777b80", "side": "a4a5a3", "belly": "d6d2c8", "mark": "c5c4be", "fin": "6a6d73", "much": 0.35, "lobes": 0.022, "lump": 0.0},
	{"id": "blotched", "name": "Dark, pale-blotched", "back": "3f4248", "side": "565960", "belly": "a19f9b", "mark": "dcd9ce", "fin": "4a4d54", "much": 0.9, "lobes": 0.022, "lump": 0.0},
	{"id": "southern", "name": "Southern, bump-headed", "back": "675f57", "side": "8c8278", "belly": "c9bfb0", "mark": "ada296", "fin": "585049", "much": 0.55, "lobes": 0.0, "lump": 1.0},
	{"id": "young", "name": "Young one", "back": "72808a", "side": "b9c1bf", "belly": "efebdf", "mark": "f2efe4", "fin": "8a959b", "much": 0.45, "lobes": 0.034, "lump": 0.0, "whole": 0.46, "deep": true},
]
const ABOUT := {"size": 1.5, "coat": "wet_skin", "speed": 0.35, "gait": "swim", "swims": true, "reach": 0.9}
const SMOOTH := -2.52  ## For kit.glow: plain wet skin, without the clay specks that pots have.
const FACE_Z := 0.50
const END_Z := -0.375

## The outline from the lips back: z, top, bottom, half thickness.
const SIDE := [[0.498, 0.022, -0.052, 0.034], [0.474, 0.082, -0.104, 0.058], [0.416, 0.166, -0.176, 0.083], [0.310, 0.250, -0.248, 0.104], [0.170, 0.312, -0.304, 0.114], [0.010, 0.338, -0.328, 0.107],
	[-0.140, 0.334, -0.324, 0.084], [-0.260, 0.314, -0.304, 0.052], [-0.345, 0.290, -0.280, 0.024]]


static func _row(k: Dictionary, v: float) -> Array:
	var x := clampf(v, 0.0, 1.0) * (SIDE.size() - 1)
	var i := mini(int(x), SIDE.size() - 2)
	var out := []
	for j in 4:
		var a: float = SIDE[i][j]
		var b: float = SIDE[i + 1][j]
		out.append(cubic_interpolate(a, b, SIDE[i - 1][j] if i > 0 else a * 2.0 - b, SIDE[i + 2][j] if i + 2 < SIDE.size() else b * 2.0 - a, x - i))
	var lump: float = k.lump
	out[1] += lump * 0.066 * exp(-pow((float(out[0]) - 0.335) / 0.080, 2.0))
	out[2] -= lump * 0.050 * exp(-pow((float(out[0]) - 0.365) / 0.075, 2.0))
	out[3] *= 1.0 + 0.10 * lump
	if k.has("deep"):  # Rounder, and deeper for its length.
		out[1] *= 1.10
		out[2] *= 1.12
	return out


static func _at(k: Dictionary, z: float) -> float:
	var low := 0.0
	var high := 1.0
	for i in 14:
		var v := (low + high) * 0.5
		if float(_row(k, v)[0]) > z:
			low = v
		else:
			high = v
	return low


## A place on the skin. `up` is -1 along the belly, 0 half way and 1 along the back.
static func skin(k: Dictionary, v: float, up: float, s: float, proud := 0.0) -> Vector3:
	var r := _row(k, v)
	var mid := (float(r[1]) + float(r[2])) * 0.5
	var half := (float(r[1]) - float(r[2])) * 0.5
	return Vector3(s * (float(r[3]) * pow(maxf(1.0 - pow(absf(up), 2.2), 0.0), 0.62) + proud), mid + up * half, r[0])


static func _some(n: float) -> float:
	return fposmod(sin(n * 78.233 + 3.7) * 43758.5453, 1.0)


## 0 to 1, soft clouds. `much` grows them.
static func _cloud(p: Vector3, seed_: float) -> float:
	var x := sin(p.z * 13.0 + seed_ + 2.2 * sin(p.y * 7.0 + seed_)) * sin(p.y * 12.0 + seed_ * 1.7 + 1.9 * sin(p.z * 8.0))
	return smoothstep(-0.15, 0.75, x)


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var id: String = k.id
	var back := Color(k.back)
	var side := Color(k.side)
	var belly := Color(k.belly)
	var mark := Color(k.mark)
	var fin := Color(k.fin)
	var much: float = k.much
	var deep := k.has("deep")
	var m := a.kit
	m.glow = SMOOTH
	a.joint("body", Vector3.ZERO)
	var ups := [-1.0, -0.94, -0.80, -0.60, -0.37, -0.13, 0.13, 0.37, 0.60, 0.80, 0.94, 1.0]
	var n: int = ups.size() - 1
	var rows := 16 if deep else 19
	m.surf(n * 2, rows + 1, func(u: float, v: float) -> Vector3:
		var i := roundi(u * n * 2)
		var up: float = ups[i] if i <= n else ups[n * 2 - i]
		var j := roundi(v * (rows + 1))
		var p := skin(k, maxf(j - 1.0, 0.0) / rows, up, 1.0 if i <= n else -1.0)
		if j == 0:
			p = Vector3(p.x * 0.1, lerpf(p.y, -0.015, 0.9), p.z + 0.002)
		return p, func(u: float, v: float, p: Vector3) -> Color:
			var r := _row(k, clampf((v * (rows + 1) - 1.0) / rows, 0.0, 1.0))
			var up := (p.y - float(r[2])) / maxf(float(r[1]) - float(r[2]), 0.001) * 2.0 - 1.0
			var c := belly.lerp(side, smoothstep(-0.85, -0.25, up)).lerp(back, smoothstep(0.15, 0.95, up))
			c = c.lerp(mark, much * _cloud(p + Vector3(0, 0, 0.02 * signf(p.x)), 1.3 + kind * 2.1) * smoothstep(-0.9, -0.5, up) * smoothstep(0.46, 0.34, p.z))
			return c.darkened(0.10 * smoothstep(-0.26, -0.34, p.z)), true)
	# The rudder: soft, thin, and rounded at the back. A southern one has an even edge.
	a.joint("rudder", Vector3(0, 0, -0.325), "body")
	var lobes: float = k.lobes
	var top: float = _row(k, 1.0)[1]
	var low: float = _row(k, 1.0)[2]
	m.surf(8, 18, func(u: float, v: float) -> Vector3:
		var y := v * 2.0 - 1.0
		var c := (1.0 - cos(u * TAU)) * 0.5
		var reach := 0.122 * pow(maxf(1.0 - y * y, 0.0), 0.33) + lobes * (0.5 + 0.5 * cos(y * PI * 4.0)) * (1.0 - y * y)
		var z := lerpf(-0.312, -0.345 - reach, c)
		return Vector3(sin(u * TAU) * 0.021 * sqrt(maxf(1.0 - y * y * 0.90, 0.0)) * (1.0 - 0.55 * c), lerpf(low, top, v) * lerpf(1.0, 0.93, c), z), func(u: float, v: float, p: Vector3) -> Color:
			var c := (1.0 - cos(u * TAU)) * 0.5
			var ray := 0.5 + 0.5 * cos((v * 2.0 - 1.0) * PI * 4.0)
			return side.lerp(fin, 0.45 + 0.35 * v).lerp(mark, 0.30 * much * _cloud(p, 4.0)).darkened(0.16 * (1.0 - ray) * c).lightened(0.10 * smoothstep(0.8, 1.0, c)), true)
	# The two tall fins, each bending in two places. They lean back, with a hard front edge and a blunt tip.
	var high := 0.44 if not deep else 0.34
	for s: float in [1.0, -1.0]:
		var from: float = _row(k, _at(k, -0.180))[1 if s > 0.0 else 2]
		var path := [Vector3(0, from - s * 0.055, -0.165), Vector3(0, from + s * high * 0.40, -0.218), Vector3(0, from + s * high * 0.76, -0.282), Vector3(0, from + s * high * (1.0 if s > 0.0 else 0.96), -0.345)]
		a.bend("top" if s > 0.0 else "low", [path[0], path[1].lerp(path[2], 0.2), path[3]], "body")
		a.loft(path, [Vector2(0.036, 0.112), Vector2(0.021, 0.088), Vector2(0.013, 0.062), Vector2(0.006, 0.026)], func(u: float, v: float, p: Vector3) -> Color:
			return fin.lerp(back, 0.4 * smoothstep(0.35, 0.0, v)).lerp(mark, 0.35 * much * _cloud(p, 2.0) * smoothstep(0.5, 0.1, v)).darkened(0.10 * v), 10, 10, Vector3.RIGHT, 1.0)
	# Small round side fins, which flutter.
	for s: float in [-1.0, 1.0]:
		var root := skin(k, _at(k, 0.075), 0.02, s, -0.012)
		a.joint("fin_l" if s < 0.0 else "fin_r", root, "body")
		m.surf(8, 5, func(u: float, v: float) -> Vector3:
			var t := v
			var w := sin(PI * clampf(0.10 + 0.86 * t, 0.0, 1.0)) * 0.066 + 0.006
			var x := cos(u * TAU)
			return root + Vector3(s * (0.010 + 0.055 * t + 0.010 * sin(PI * t) + 0.008 * sin(u * TAU) * (1.0 - t)), x * w + 0.020 * t, -0.125 * t + 0.010), func(_u: float, v: float, _p: Vector3) -> Color: return side.lerp(fin, 0.55 + 0.30 * v), true)
	a.on("body")
	m.glow = Figure.FACE
	# The gill: one small dark opening just ahead of the side fin.
	for s: float in [-1.0, 1.0]:
		_disc(m, func(x: float, y: float) -> Vector3: return skin(k, _at(k, 0.128 + x * 0.013), 0.03 + y * 0.115, s, 0.0035), fin.darkened(0.45), s)
	# A small round mouth, always a little open, with pale lips and a beak inside.
	var lips := Vector3(0, -0.015, 0.486)
	m.surf(12, 7, func(u: float, v: float) -> Vector3:
		var q: Array = [[0.052, -0.030], [0.046, 0.004], [0.041, 0.022], [0.032, 0.030], [0.023, 0.024], [0.019, 0.006], [0.016, -0.010], [0.001, -0.012]][roundi(v * 7.0)]
		return lips + Vector3(cos(u * TAU) * float(q[0]) * 0.92, sin(u * TAU) * float(q[0]), q[1]), func(_u: float, v: float, _p: Vector3) -> Color: return side.lerp(belly, 0.35).lerp(belly.lerp(Color("c9a59a"), 0.35), smoothstep(0.1, 0.4, v)) if v < 0.62 else Color("33262a"), true)
	m.ball(lips + Vector3(0, 0.0155, 0.013), Vector3(0.0125, 0.0070, 0.0090), Color("efe7d3"), 6, 4)
	m.ball(lips + Vector3(0, -0.0155, 0.011), Vector3(0.0125, 0.0070, 0.0090), Color("efe7d3"), 6, 4)
	# Big round eyes with a fleshy rim.
	var big := 1.28 if deep else 1.0
	var eye := skin(k, _at(k, 0.360), 0.22, 1.0, -0.014)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3((eye.x - 0.004) * s, eye.y, eye.z), Vector3(0.026, 0.047, 0.047) * big, side.lerp(back, 0.45), 11, 5)
	m.glow = SMOOTH
	a.eyes(eye, 0.034 * big, Color("c3b89f"), Vector3(0.93, 0.10, 0.36), 0.74, "body")


## A small round patch on the skin. `shape` takes x and y, -1 to 1.
static func _disc(m: MeshKit, shape: Callable, color: Color, s: float) -> void:
	var from := m.points.size()
	for i in 9:
		var t := i * TAU / 9.0
		m._point(shape.call(cos(t), sin(t)), Vector3(s, 0, 0), color, 0.0)
	for i in range(1, 8):
		m.indices.append_array([from, from + i, from + i + 1] if s > 0.0 else [from, from + i + 1, from + i])
	# Which way round is right depends on the side: check one.
	var start := m.indices.size() - 21
	var p := m.points[m.indices[start]]
	if (m.points[m.indices[start + 2]] - p).cross(m.points[m.indices[start + 1]] - p).x * s < 0.0:
		for i in range(start, m.indices.size(), 3):
			var was := m.indices[i + 1]
			m.indices[i + 1] = m.indices[i + 2]
			m.indices[i + 2] = was


## Both tall fins to one side together, then both to the other. Tips follow, and the body rocks the other way.
static func _scull(a: Animal, much: float, rate: float) -> void:
	var t := a.clock * TAU * rate
	var lean := sin(t)
	var late := sin(t - 0.95)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var row := "top" if i == 0 else "low"
		a.tilt(row + "_1", Vector3(0, 0.42 * much * cos(t), s * 0.62 * much * lean))
		a.tilt(row + "_2", Vector3(0, 0.25 * much * cos(t - 0.9), s * 0.58 * much * late))
	a.tilt("rudder", Vector3(0, 0.22 * much * sin(t - 0.6), 0))
	a.tilt("body", Vector3(0, 0.07 * much * cos(t), 0))
	a.slide("body", Vector3(-0.022 * much * lean, 0, 0))
	for s: float in [-1.0, 1.0]:
		a.tilt("fin_l" if s < 0.0 else "fin_r", Vector3(0, s * (-0.22 + 0.24 * sin(a.clock * 6.2 + s)), 0))


static func act(a: Animal, what: String, t: float) -> void:
	var k: Dictionary = KINDS[a.kind]
	a.swell("all", Vector3.ONE * float(k.get("whole", 1.0)))
	var quick := 1.5 if k.has("whole") else 1.0
	match what:
		"habit":  # Lies over on its side at the top of the water to warm up, and waves one fin at nobody.
			var over := smoothstep(0.0, 1.8, t)
			_scull(a, 0.20 * (1.0 - 0.7 * over), 0.25)
			a.tilt("all", Vector3(0, 0, -1.42 * over))
			a.slide("all", Vector3(0, 0.020 * sin(a.clock * 1.3) * over, 0))
			a.tilt("body", Vector3(0.03 * sin(a.clock * 0.9), 0.06 * sin(a.clock * 1.1), 0) * over)
			var wave := smoothstep(1.4, 2.4, t) * (0.55 + 0.45 * sin(t * 0.8))
			a.tilt("top_1", Vector3(0, 0, wave * (0.42 + 0.26 * sin(t * 2.9))))
			a.tilt("top_2", Vector3(0, 0, wave * (0.30 + 0.40 * sin(t * 2.9 - 0.9))))
			a.tilt("fin_l", Vector3(0, -0.25 * sin(t * 2.0), 0) * over)
		"gentle":  # Tilts its nose up, turns one big eye to you, and holds it there.
			var g := Animal.during(t, 0.0, 3.7, 0.8)
			_scull(a, lerpf(0.45, 0.16, g), 0.32)
			a.tilt("all", Vector3(0, -0.42 * g, 0))
			a.tilt("body", Vector3(-0.40 * g, 0, 0.26 * g))
			a.slide("all", Vector3(0, 0.05 * g, 0))
		"sleep":
			a.shut = true
			_scull(a, 0.14, 0.12)
			a.tilt("body", Vector3(-0.10, 0, 0.16 + 0.05 * sin(a.clock * 0.5)))
		"wary":
			_scull(a, 0.35, 0.5)
		"go", "run":
			var hard := 1.0 if what == "go" else 1.2
			_scull(a, hard, 0.45 * hard * quick)
			a.tilt("body", Vector3(clampf(-a.climb * 0.8, -0.5, 0.5), 0, 0))
		_:
			_scull(a, 0.62, 0.32 * quick)
			a.tilt("body", Vector3(clampf(-a.climb * 0.8, -0.5, 0.5) - 0.04 * sin(a.clock * 0.6), 0, 0.05 * sin(a.clock * 0.45)))
