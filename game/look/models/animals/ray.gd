extends RefCounted
## Rays that glide over the shallows: a wide smooth stingray, a round ribbontail, an eagle ray that flies, and a fiddler ray.
## The disc is drawn in rings out to an outline, and spots, stripes and patches are laid on it by asking Disc how high its back is.
## The manta uses Disc too.

const KINDS := [
	{"id": "smooth", "name": "Smooth stingray", "back": "5d5751", "edge": "4a4541", "belly": "ece6da", "mark": "d8d2c4", "iris": "6a5a42"},
	{"id": "ribbontail", "name": "Blue-spotted ribbontail", "whole": 0.72, "back": "a79571", "edge": "958363", "belly": "f1ebdd", "mark": "3f8fd0", "iris": "cdb464"},
	{"id": "eagle", "name": "Eagle ray", "back": "34343f", "edge": "2b2b35", "belly": "f4efe4", "mark": "ece9de", "iris": "6b5c48"},
	{"id": "fiddler", "name": "Fiddler ray", "back": "9c8a72", "edge": "8b7a65", "belly": "f1ebdd", "mark": "bdb4bb", "iris": "a8946a"},
]
const ABOUT := {"size": 0.95, "coat": "wet_skin", "speed": 0.55, "gait": "swim", "swims": true, "hidden": ["sand"], "reach": 0.4}

## Half of each outline, from the snout round the right side to the root of the tail: x and z.
const OUTLINES := {
	"smooth": [Vector2(0, 0.375), Vector2(0.10, 0.345), Vector2(0.25, 0.255), Vector2(0.40, 0.120), Vector2(0.473, -0.020), Vector2(0.435, -0.165), Vector2(0.31, -0.290), Vector2(0.16, -0.360), Vector2(0, -0.375)],
	"ribbontail": [Vector2(0, 0.385), Vector2(0.10, 0.360), Vector2(0.21, 0.280), Vector2(0.295, 0.130), Vector2(0.320, -0.030), Vector2(0.285, -0.190), Vector2(0.20, -0.310), Vector2(0.10, -0.370), Vector2(0, -0.380)],
	"eagle": [Vector2(0, 0.215), Vector2(0.085, 0.200), Vector2(0.19, 0.150), Vector2(0.345, 0.030), Vector2(0.505, -0.130), Vector2(0.350, -0.125), Vector2(0.200, -0.180), Vector2(0.090, -0.250), Vector2(0, -0.265)],
	"fiddler": [Vector2(0, 0.430), Vector2(0.09, 0.412), Vector2(0.185, 0.330), Vector2(0.245, 0.200), Vector2(0.262, 0.060), Vector2(0.235, -0.070), Vector2(0.165, -0.150), Vector2(0.08, -0.165), Vector2(0, -0.170)],
}


## A flat fish's body: an outline, and how thick it is inside it.
class Disc:
	var rim := PackedVector2Array()  ## Once round, from the front over the +x side.
	var middle := Vector2.ZERO
	var top := 0.07
	var low := 0.035
	var ridge := 0.2  ## How wide the thick middle is.
	var wing := 0.22  ## How thick the wings are against the middle.
	var flat := 2.4  ## The higher this is, the later the skin falls away towards the rim.
	var bumps := []  ## [Vector2 where, how high, how wide]
	var steps := 36

	func _init(half: Array, steps_ := 36) -> void:
		steps = steps_
		var m := half.size() - 1
		var n := steps / 2
		for i in steps:
			var k := i if i <= n else steps - i
			var x := float(k) / n * m
			var j := mini(int(x), m - 1)
			var a: Vector2 = half[j]
			var b: Vector2 = half[j + 1]
			var before: Vector2 = half[j - 1] if j > 0 else Vector2(-half[1].x, half[1].y)
			var after: Vector2 = half[j + 2] if j + 2 <= m else Vector2(-half[m - 1].x, half[m - 1].y)
			var p := a.cubic_interpolate(b, before, after, x - j)
			rim.append(p if i <= n else Vector2(-p.x, p.y))

	## 0 in the middle and 1 at the rim.
	func out(x: float, z: float) -> float:
		var d := Vector2(x, z) - middle
		if d.length_squared() < 1e-9:
			return 0.0
		for i in rim.size():
			var a := rim[i] - middle
			var b := rim[(i + 1) % rim.size()] - middle
			var ca := a.cross(d)
			var cb := d.cross(b)
			var whole := a.cross(b)
			if signf(ca) * signf(whole) >= -1e-6 and signf(cb) * signf(whole) >= -1e-6 and d.dot(a + b) > 0.0 and absf(whole) > 1e-9:
				return (ca + cb) / whole
		return 1.0

	func height(x: float, z: float, r: float, below := false) -> float:
		var k := pow(maxf(0.0, 1.0 - pow(clampf(r, 0.0, 1.0), flat)), 0.7) * (wing + (1.0 - wing) * exp(-x * x / (ridge * ridge)))
		if below:
			return -low * k
		var y := top * k
		for b: Array in bumps:
			y += float(b[1]) * exp(-(b[0] as Vector2).distance_squared_to(Vector2(x, z)) / (float(b[2]) * float(b[2])))
		return y

	## A place on the skin, `proud` above it.
	func at(x: float, z: float, proud := 0.0, below := false) -> Vector3:
		return Vector3(x, height(x, z, out(x, z), below) + (-proud if below else proud), z)

	## The whole skin in one go. `color` takes (point, how far out, whether it is the underside).
	func draw(m: MeshKit, rows: int, color: Callable) -> void:
		m.surf(steps, rows, func(u: float, v: float) -> Vector3:
			var i := roundi(u * steps) % steps
			var r := sin(v * PI)
			var p := middle.lerp(rim[i], r)
			return Vector3(p.x, height(p.x, p.y, r, v > 0.5), p.y), func(_u: float, v: float, p: Vector3) -> Color: return color.call(p, sin(v * PI), v > 0.5), true)

	## A round spot that lies on the skin.
	func dot(m: MeshKit, x: float, z: float, size: float, color: Color, below := false, long := 1.0, sides := 7, proud := 0.0) -> void:
		var up := proud if proud > 0.0 else 0.0018 + size * 0.05
		var from := m.points.size()
		m.surf(sides, 1, func(u: float, v: float) -> Vector3:
			return at(x + sin(u * TAU) * size * v, z + cos(u * TAU) * size * long * v, up if v < 0.5 else up * 0.55, below), color, true, false)
		if below:
			_over(m, sides * 3)
		_lie(m, from, below)

	## A patch between two lines on the skin, each a list of Vector2.
	func patch(m: MeshKit, one: Array, two: Array, color: Variant, nu := 8, nv := 2, proud := 0.004, below := false) -> void:
		var start := m.indices.size()
		var from := m.points.size()
		m.surf(nu, nv, func(u: float, v: float) -> Vector3:
			var p := _along(one, u).lerp(_along(two, u), v)
			return at(p.x, p.y, proud, below), color, false, false)
		if below:
			_over(m, m.indices.size() - start)
		_lie(m, from, below)

	## Shines as the skin under it does, so that it looks painted on.
	func _lie(m: MeshKit, from: int, below: bool) -> void:
		for i in range(from, m.points.size()):
			var p := m.points[i]
			var e := 0.006
			var n := Vector3(at(p.x - e, p.z, 0.0, below).y - at(p.x + e, p.z, 0.0, below).y, 2.0 * e, at(p.x, p.z - e, 0.0, below).y - at(p.x, p.z + e, 0.0, below).y).normalized()
			m.normals[i] = -n if below else n

	## An open sheet always faces up. One on the belly has to face down.
	func _over(m: MeshKit, count: int) -> void:
		for i in range(m.indices.size() - count, m.indices.size(), 3):
			var was := m.indices[i + 1]
			m.indices[i + 1] = m.indices[i + 2]
			m.indices[i + 2] = was

	static func _along(list: Array, u: float) -> Vector2:
		var x := u * (list.size() - 1)
		var i := mini(int(x), list.size() - 2)
		var a: Vector2 = list[i]
		var b: Vector2 = list[i + 1]
		return a.cubic_interpolate(b, list[i - 1] if i > 0 else a * 2.0 - b, list[i + 2] if i + 2 < list.size() else b * 2.0 - a, x - i)


## A steady number from 0 to 1.
static func some(n: float) -> float:
	return fposmod(sin(n * 78.233 + 3.7) * 43758.5453, 1.0)


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var id: String = k.id
	var back := Color(k.back)
	var edge := Color(k.edge)
	var belly := Color(k.belly)
	var mark := Color(k.mark)
	var m := a.kit
	var d := Disc.new(OUTLINES[id], 32 if id in ["eagle", "fiddler"] else 36)
	var half := 0.0
	var front: float = OUTLINES[id][0].y
	var rear: float = OUTLINES[id][-1].y
	for p in d.rim:
		half = maxf(half, p.x)
	var eye := Vector2(0.058, 0.185)
	match id:
		"smooth":
			d.top = 0.080
			d.ridge = 0.20
			eye = Vector2(0.066, 0.205)
		"ribbontail":
			d.top = 0.070
			d.ridge = 0.17
			eye = Vector2(0.056, 0.215)
		"eagle":
			d.middle = Vector2(0, -0.02)
			d.top = 0.085
			d.low = 0.045
			d.ridge = 0.13
			d.wing = 0.16
			eye = Vector2(0.071, 0.232)
		"fiddler":
			d.middle = Vector2(0, 0.10)
			d.top = 0.062
			d.low = 0.032
			d.ridge = 0.14
			eye = Vector2(0.050, 0.265)
	if id != "eagle":
		for s: float in [-1.0, 1.0]:
			d.bumps.append([Vector2(eye.x * s, eye.y - 0.012), 0.017, 0.034])
	# Four joints along each edge, so that a wave can run down it.
	a.joint("body", Vector3.ZERO)
	for side: String in ["l", "r"]:
		var s := -1.0 if side == "l" else 1.0
		for i in 4:
			a.joint("wing_%s_%d" % [side, i + 1], Vector3(half * (0.16 if id == "eagle" else 0.34) * s, 0, lerpf(front, rear, (i + 0.5) / 4.0)), "body")
	var trunk: int = a.names["body"]
	var first := {-1.0: int(a.names["wing_l_1"]), 1.0: int(a.names["wing_r_1"])}
	var skin := func(p: Vector3) -> PackedVector2Array:
		var w := smoothstep(half * (0.16 if id == "eagle" else 0.34), half * (0.75 if id == "eagle" else 1.0), absf(p.x))
		if id == "eagle":
			w *= 0.95
		var x := clampf((p.z - front) / (rear - front) * 4.0 - 0.5, 0.0, 3.0)
		var i := mini(int(x), 2)
		var j: int = first[1.0 if p.x > 0.0 else -1.0]
		return PackedVector2Array([Vector2(trunk, 1.0 - w), Vector2(j + i, w * (1.0 - x + i)), Vector2(j + i + 1, w * (x - i))])
	a._from_here(skin)
	d.draw(m, 12, func(p: Vector3, r: float, below: bool) -> Color:
		if below:
			return belly.lerp(back, 0.55 * smoothstep(0.90, 1.0, r))
		var c := back.lerp(edge, smoothstep(0.45, 0.95, r))
		if id == "smooth":
			c = c.lightened(0.05 * sin(p.x * 23.0 + 1.0) * sin(p.z * 19.0))
		if id == "fiddler":
			c = c.lerp(Color("8b7050"), 0.25 * smoothstep(0.2, 0.9, sin(p.x * 31.0) * sin(p.z * 27.0 + 1.0)))
		return c)
	match id:
		"smooth":  # Irregular rows of small pale spots beside the head, and pores of the same along the shoulders.
			for i in 13:
				for s: float in [-1.0, 1.0]:
					var t := i / 12.0
					d.dot(m, s * (0.125 + 0.050 * sin(t * 2.6) + 0.010 * some(i + s)), lerpf(0.255, 0.010, t) + 0.008 * some(i * 3.0 + s), 0.0072 + 0.0035 * some(i * 5.0 + s), mark, false, 1.0, 6)
			for i in 7:
				for s: float in [-1.0, 1.0]:
					d.dot(m, s * (0.205 + 0.035 * sin(i * 0.5) + 0.012 * some(i * 7.0 + s)), 0.165 - i * 0.033, 0.0062 + 0.003 * some(i * 2.0 + s), mark.lerp(back, 0.15), false, 1.0, 6)
		"ribbontail":  # Large blue spots in the middle, smaller and closer towards the edge.
			for ring in 5:
				var count: int = [1, 5, 10, 15, 25][ring]
				for i in count:
					var n := ring * 31.0 + i
					var angle := (i + 0.5 * (ring % 2) + 0.35 * (some(n) - 0.5)) / count * TAU
					var r: float = [0.0, 0.27, 0.51, 0.725, 0.90][ring] + 0.05 * (some(n + 0.4) - 0.5) * (0.5 if ring == 4 else 1.0)
					var p := Vector2(sin(angle), cos(angle)) * 0.4
					p *= r / maxf(d.out(p.x, p.y), 0.01)
					if absf(absf(p.x) - eye.x) < 0.045 and p.y > eye.y - 0.075 and p.y < eye.y + 0.045:
						continue
					d.dot(m, p.x, p.y, [0.021, 0.021, 0.0185, 0.0145, 0.0095][ring] * (0.88 + 0.28 * some(n + 0.8)), mark, false, 1.0, 7 if ring < 4 else 6)
		"eagle":  # White spots in loose rows over the back half and out along the wings.
			for row in 7:
				for i in range(-9, 10):
					var x := (i + 0.5 * (row % 2)) * 0.054
					var z := 0.118 - row * 0.050 + 0.012 * (some(row * 19.0 + i) - 0.5)
					var r := d.out(x, z)
					if r > 0.88:
						continue
					d.dot(m, x, z, 0.0125 * (0.72 + 0.45 * some(row * 7.0 + i)) * (1.0 - 0.30 * absf(x) / half), mark, false, 1.0, 6)
		"fiddler":  # Pale lilac bands with dark edges: across the snout, behind the eyes, and a triangle between.
			var dark := Color("5d4738")
			var lines := [
				[Vector2(-0.150, 0.285), Vector2(-0.095, 0.262), Vector2(-0.072, 0.215), Vector2(-0.105, 0.165), Vector2(-0.185, 0.130)],
				[Vector2(0.0, 0.222), Vector2(-0.030, 0.178), Vector2(-0.060, 0.135)], [Vector2(-0.060, 0.135), Vector2(0.0, 0.128), Vector2(0.060, 0.135)],
				[Vector2(-0.105, 0.135), Vector2(-0.080, 0.060), Vector2(-0.105, -0.010), Vector2(-0.180, -0.060)],
				[Vector2(-0.215, 0.220), Vector2(-0.190, 0.185), Vector2(-0.215, 0.060)],
				[Vector2(-0.030, 0.060), Vector2(-0.038, 0.0), Vector2(-0.030, -0.090)],
				[Vector2(-0.040, 0.385), Vector2(-0.075, 0.330), Vector2(-0.120, 0.320)],
			]
			for lift in 2:
				var wide := 0.0125 if lift == 0 else 0.0072
				for i in lines.size():
					for s: float in ([1.0] if i == 2 else [-1.0, 1.0]):
						var line: Array = lines[i].map(func(q: Vector2) -> Vector2: return Vector2(q.x * s, q.y))
						var one := []
						var two := []
						for j in line.size():
							var way: Vector2 = ((line[mini(j + 1, line.size() - 1)] as Vector2) - (line[maxi(j - 1, 0)] as Vector2)).normalized().orthogonal() * wide
							one.append(line[j] + way)
							two.append(line[j] - way)
						d.patch(m, one, two, dark if lift == 0 else mark, 8, 1, 0.0025 + 0.0022 * lift)
	a.on("body")
	# Mouth and gills on the white side.
	d.patch(m, [Vector2(-0.040, front * 0.52), Vector2(0, front * 0.55), Vector2(0.040, front * 0.52)], [Vector2(-0.040, front * 0.49), Vector2(0, front * 0.50), Vector2(0.040, front * 0.49)], Color("8d7770"), 4, 1, 0.003, true)
	for s: float in [-1.0, 1.0]:
		for i in 5:
			d.dot(m, s * (0.075 - 0.006 * i), front * 0.33 - i * 0.026, 0.017, Color("a39489"), true, 0.16, 6)
	if id == "eagle":  # The head stands clear of the wings, with a bill like a duck's.
		m.glow = Figure.FACE
		a.loft([Vector3(0, 0.014, 0.110), Vector3(0, 0.022, 0.205), Vector3(0, 0.010, 0.275), Vector3(0, -0.012, 0.345)], [Vector3(0.082, 0.052, 0.040), Vector3(0.075, 0.046, 0.040), Vector3(0.056, 0.030, 0.030), Vector3(0.034, 0.010, 0.012)],
				func(u: float, v: float, _p: Vector3) -> Color: return belly.lerp(back.lightened(0.10 * smoothstep(0.75, 1.0, v)), smoothstep(-0.35, 0.0, Figure.up_of(u))), 14, 9)
		m.glow = 0.0
		for q: Vector3 in [Vector3(0.028, 0.064, 0.165), Vector3(-0.028, 0.064, 0.165), Vector3(0, 0.069, 0.200), Vector3(0.026, 0.056, 0.235), Vector3(-0.026, 0.056, 0.235)]:
			m.ball(q, Vector3(0.008, 0.0045, 0.008), mark, 6, 3)
		a.eyes(Vector3(0.069, 0.036, 0.215), 0.0165, null, Vector3(0.90, 0.22, 0.38), 0.66, "body")
	else:
		var y := d.at(eye.x, eye.y).y
		for s: float in [-1.0, 1.0]:  # The breathing hole behind each eye.
			d.dot(m, s * (eye.x + 0.006), eye.y - 0.038, 0.0125, Color("2b2627"), false, 1.35, 7, 0.004)
			m.ball(Vector3(s * (eye.x - 0.004), y - 0.002, eye.y - 0.007), Vector3(0.0225, 0.0190, 0.026), back.lerp(edge, 0.6), 8, 5)  # A heavy lid.
		a.eyes(Vector3(eye.x + 0.002, y - 0.006, eye.y + 0.002), 0.0185, Color(k.iris), Vector3(0.78, 0.34, 0.52), 0.84, "body")
	# Hip fins either side of the root of the tail.
	if id != "fiddler":
		for s: float in [-1.0, 1.0]:
			var out := 0.62 if id == "eagle" else 1.0
			a.loft([Vector3(0.050 * s * out, 0.004, rear + 0.075), Vector3(0.082 * s * out, 0.0, rear + 0.005), Vector3(0.092 * s * out, -0.004, rear - 0.045)], [Vector2(0.034, 0.013), Vector2(0.036, 0.010), Vector2(0.020, 0.005)],
					func(u: float, _v: float, _p: Vector3) -> Color: return belly.lerp(edge, smoothstep(-0.3, 0.1, Figure.up_of(u))), 8, 4, Vector3.LEFT)
	match id:
		"smooth":
			var path := [Vector3(0, 0.004, rear + 0.085), Vector3(0, 0.010, rear - 0.12), Vector3(0, 0.008, rear - 0.33), Vector3(0, 0.004, rear - 0.56)]
			a.bend("tail", path, "body")
			a.loft(path, [Vector2(0.056, 0.026), Vector2(0.034, 0.024), Vector2(0.017, 0.014), Vector2(0.005, 0.005)], func(u: float, _v: float, _p: Vector3) -> Color: return belly.darkened(0.1).lerp(edge, smoothstep(-0.7, -0.2, Figure.up_of(u))), 8, 9, Vector3.LEFT)
			a.loft([Vector3(0, 0.026, rear - 0.20), Vector3(0, 0.024, rear - 0.35)], [Vector2(0.007, 0.005), Vector2(0.002, 0.002)], Color("cfc4ae"), 6, 2)
		"ribbontail":
			var path := [Vector3(0, 0.004, rear + 0.085), Vector3(0, 0.010, rear - 0.16), Vector3(0, 0.010, rear - 0.42), Vector3(0, 0.006, rear - 0.72)]
			a.bend("tail", path, "body")
			a.loft(path, [Vector2(0.050, 0.024), Vector2(0.027, 0.020), Vector2(0.017, 0.014), Vector2(0.004, 0.005)], func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				return belly.lerp(back, smoothstep(-0.75, -0.3, up)).lerp(mark, smoothstep(0.42, 0.18, absf(up - 0.5)) * smoothstep(0.02, 0.12, v) * smoothstep(0.98, 0.80, v)), 12, 11, Vector3.LEFT)
			a.sheet(8, 1, func(u: float, v: float) -> Vector3:
				return Vector3(0.002 * sin(u * 5.0), lerpf(0.006, 0.004, u) - v * 0.040 * pow(sin(PI * (0.12 + 0.86 * u)), 0.6), rear - 0.26 - u * 0.47), edge.lerp(mark, 0.35))
		"eagle":
			var path := [Vector3(0, 0.024, rear + 0.10), Vector3(0, 0.014, rear - 0.22), Vector3(0, 0.008, rear - 0.55), Vector3(0, 0.004, rear - 0.95)]
			a.bend("tail", path, "body")
			a.loft(path, [Vector2(0.034, 0.030), Vector2(0.0095, 0.0095), Vector2(0.0065, 0.0065), Vector2(0.003, 0.003)], edge, 7, 12)
			a.loft([Vector3(0, 0.034, rear + 0.035), Vector3(0, 0.058, rear - 0.030), Vector3(0, 0.062, rear - 0.060)], [Vector2(0.007, 0.024), Vector2(0.006, 0.018), Vector2(0.002, 0.004)], edge, 6, 3)
		"fiddler":
			var path := [Vector3(0, 0.014, 0.02), Vector3(0, 0.010, -0.20), Vector3(0, 0.006, -0.40), Vector3(0, 0.004, -0.62)]
			a.bend("tail", path, "body")
			a.loft(path, [Vector3(0.105, 0.045, 0.030), Vector3(0.062, 0.033, 0.026), Vector3(0.032, 0.022, 0.018), Vector3(0.010, 0.010, 0.010)], func(u: float, v: float, _p: Vector3) -> Color:
				return belly.lerp(back.lerp(edge, 0.5 + 0.5 * sin(v * 34.0)), smoothstep(-0.45, -0.05, Figure.up_of(u))), 12, 10, Vector3.LEFT)
			for z: float in [-0.265, -0.420]:  # Two fins on the tail, then a rounded one at its end.
				a.loft([Vector3(0, 0.018, z + 0.020), Vector3(0, 0.060, z - 0.012), Vector3(0, 0.092, z - 0.048)], [Vector2(0.008, 0.042), Vector2(0.0055, 0.034), Vector2(0.002, 0.014)], edge, 6, 4)
			a.loft([Vector3(0, 0.008, -0.545), Vector3(0, 0.020, -0.630), Vector3(0, 0.030, -0.705)], [Vector2(0.009, 0.030), Vector2(0.006, 0.046), Vector2(0.002, 0.024)], edge, 6, 5)
			for s: float in [-1.0, 1.0]:
				a.loft([Vector3(0.050 * s, 0.002, -0.110), Vector3(0.108 * s, -0.004, -0.200), Vector3(0.092 * s, -0.006, -0.265)], [Vector2(0.050, 0.012), Vector2(0.040, 0.008), Vector2(0.014, 0.004)], func(u: float, _v: float, _p: Vector3) -> Color: return belly.lerp(edge, smoothstep(-0.3, 0.1, Figure.up_of(u))), 8, 4, Vector3.LEFT)
	if id == "eagle":  # Never buries itself.
		return
	# The sand it settles under. Out of sight until then.
	a.joint("sand", Vector3(0, -0.030, 0), "body")
	m.surf(24, 7, func(u: float, v: float) -> Vector3:
		var i := u * d.steps
		var p := d.rim[int(i) % d.steps].lerp(d.rim[(int(i) + 1) % d.steps], fposmod(i, 1.0))
		var r := v * 1.22
		var at := d.middle.lerp(p, r)
		var near := minf(at.distance_to(eye), at.distance_to(Vector2(-eye.x, eye.y)))
		var lump := 0.006 * sin(at.x * 21.0 + 1.0) * sin(at.y * 17.0)
		var y := d.height(at.x, at.y, minf(r, 1.0)) + lerpf(0.004, 0.022, smoothstep(0.025, 0.09, near)) + lump
		return Vector3(at.x, lerpf(y, -0.034, smoothstep(0.93, 1.22, r)), at.y), func(u: float, v: float, _p: Vector3) -> Color: return Color("cdbb93").darkened(0.05 + 0.05 * sin(u * 40.0) * sin(v * 17.0)), true, false)


## A wave down both edges. `much` in radians, `rate` in waves a second.
static func glide(a: Animal, much: float, rate: float) -> void:
	var id: String = KINDS[a.kind].id
	var t := a.clock * TAU * rate
	for side: String in ["l", "r"]:
		var s := -1.0 if side == "l" else 1.0
		for i in 4:
			var lift := 0.0
			match id:
				"eagle":  # Flies: the whole wing beats, the trailing edge a little behind.
					lift = much * (1.25 * sin(t * 0.72 - i * 0.32) + 0.22)
				"fiddler":
					lift = much * 0.28 * sin(t - i * 1.2)
				_:
					lift = much * (0.55 + 0.17 * i) * sin(t - i * 1.45) + much * 0.10
			a.tilt("wing_%s_%d" % [side, i + 1], Vector3(0, 0, lift * s))
	if id == "eagle":
		a.slide("body", Vector3(0, -0.030 * much * 2.0 * sin(t * 0.72 - 0.4), 0))
	if id == "fiddler":  # Swims with its tail, as a shark does.
		a.ripple("tail", much * 0.42, rate, 0.9)
		a.tilt("body", Vector3(0, 0.05 * sin(t + 0.6), 0))
	else:
		a.ripple("tail", 0.055, rate * 0.35, 0.7)


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("whole", 1.0)))  # How big it is beside the other kinds.
	match what:
		"habit" when KINDS[a.kind].id == "eagle":  # Hangs nose down and roots along the bottom with its bill, as it does for shellfish.
			var k := smoothstep(0.0, 1.0, t)
			glide(a, 0.20, 0.8)
			var nod := sin(t * 5.2) * (0.5 + 0.5 * sin(t * 0.9))
			a.tilt("body", Vector3((0.46 + 0.07 * nod) * k, 0.16 * a.chance(floorf(a.clock * 0.7)) * k, 0))
			a.slide("body", Vector3(0, 0.03, 0.012 * nod) * k)
			a.curl("tail", Vector3(-0.35 * k, 0, 0))
		"habit":  # Settles, flicks sand over its back with its edges, and lies there with only its eyes showing.
			# A ribbontail seldom covers itself. It works itself into a hollow, up to the edges.
			var busy := Animal.during(t, 0.5, 2.9, 0.5)
			for side: String in ["l", "r"]:
				var s := -1.0 if side == "l" else 1.0
				for i in 4:
					a.tilt("wing_%s_%d" % [side, i + 1], Vector3(0, 0, s * busy * (0.10 + 0.26 * sin(t * 15.0 - i * 1.3))))
			a.slide("body", Vector3(0, -0.02 * smoothstep(0.0, 0.8, t) + 0.006 * busy * sin(t * 15.0), 0))
			var k := smoothstep(1.0, 3.0, t)
			if k > 0.0:
				a.show_part("sand", smoothstep(0.0, 0.15, k))
				a.swell("sand", Vector3(1.0, lerpf(0.05, 0.42 if KINDS[a.kind].id == "ribbontail" else 1.0, k), 1.0))
			a.curl("tail", Vector3(0, 0.12 * a.chance(floorf(a.clock * 0.3)) * k, 0))
		"gentle":  # Comes along the edge and lifts one wing tip into the air.
			var k := Animal.during(t, 0.0, 3.6, 0.6)
			glide(a, 0.24 * (1.0 - 0.7 * k), 0.8)
			a.tilt("body", Vector3(-0.10 * k, 0, 0.20 * k))
			var wave := 0.09 * sin(t * 5.0) * k
			for i in 4:
				a.tilt("wing_r_%d" % (i + 1), Vector3(0, 0, k * [0.30, 0.58, 0.62, 0.40][i] + wave))
		"sleep":
			a.shut = true
			glide(a, 0.025, 0.18)
			a.breathe("body", 0.02, 0.2)
		"wary":
			glide(a, 0.05, 0.5)
		"go", "run":
			glide(a, 0.42 if what == "go" else 0.50, 1.05 if what == "go" else 1.6)
			a.tilt("body", Vector3(clampf(-a.climb * 0.4, -0.35, 0.35), 0, 0))
		_:  # Rest and swim: an idle ripple, just enough to stay up.
			var k := clampf(a.pace / float(ABOUT.speed), 0.0, 1.0)
			glide(a, lerpf(0.20, 0.38, k), 0.75)
			a.tilt("body", Vector3(clampf(-a.climb * 0.4, -0.35, 0.35), 0, 0.03 * sin(a.clock * 0.7)))
