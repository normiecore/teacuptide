extends RefCounted
## Tree frogs: a wide soft head without a neck, eyes set on the sides, legs folded away under it, and a round pad on every toe.

const KINDS := [
	{"id": "green", "name": "Green tree frog", "back": "75925f", "belly": "efeadb", "lip": "dfe2c4", "lip_wide": 0.0016, "hand": "a9b483", "thigh": "8a8f5e", "eye": "c69c44", "fat": 1.10, "whole": 1.0, "ridge": true},
	{"id": "white_lipped", "name": "White-lipped", "back": "6a9f4a", "belly": "efe8d8", "lip": "f4f0e6", "lip_wide": 0.0038, "hand": "c99a8a", "thigh": "b87f74", "eye": "9c8a6a", "fat": 0.86, "whole": 1.18},
	{"id": "red_eyed", "name": "Red-eyed", "back": "7fa34c", "belly": "dcc04e", "lip": "d9bd4a", "lip_wide": 0.0012, "hand": "d3a85e", "thigh": "63405e", "eye": "b4482f", "fat": 0.80, "whole": 0.76},
	{"id": "dainty", "name": "Dainty", "back": "8fb155", "belly": "d9c472", "lip": "d8c860", "lip_wide": 0.0012, "hand": "d4b965", "thigh": "6e4a52", "eye": "c98a3e", "fat": 0.78, "whole": 0.62, "stripe": "ece6a0"},
	{"id": "blue", "name": "Green tree frog, blue form", "back": "6592a6", "belly": "ecebe2", "lip": "d3dfdf", "lip_wide": 0.0016, "hand": "8fb3bd", "thigh": "6c93a3", "eye": "c69c44", "fat": 1.10, "whole": 1.0, "ridge": true},
]
const ABOUT := {"size": 0.22, "coat": "wet_skin", "speed": 0.55, "stride": 0.42, "gait": "hop", "leap": 0.14, "reach": 0.25, "perch": true,
	"face": {"yaw": 0.70, "top": 0.05}}
const OFF := Vector3(0.097, 0, 0.170)  ## Where the glaze has no big specks. See _clean().
const HIP := Vector3(0, 0.036, -0.066)
const ARM := Vector3(0.040, 0.066, 0.030)
## From the nose back: z, height of the middle, half the width, and how far it reaches up and down from there.
const SHAPE := [
	[0.1120, 0.0880, 0.0010, 0.0010, 0.0010], [0.1105, 0.0880, 0.0140, 0.0085, 0.0080], [0.1040, 0.0885, 0.0260, 0.0155, 0.0135],
	[0.0920, 0.0895, 0.0380, 0.0225, 0.0190], [0.0740, 0.0900, 0.0480, 0.0280, 0.0240], [0.0540, 0.0890, 0.0535, 0.0315, 0.0300],
	[0.0300, 0.0830, 0.0520, 0.0330, 0.0390], [0.0050, 0.0735, 0.0550, 0.0345, 0.0470], [-0.0250, 0.0620, 0.0580, 0.0340, 0.0480],
	[-0.0520, 0.0510, 0.0520, 0.0310, 0.0420], [-0.0750, 0.0420, 0.0390, 0.0250, 0.0330], [-0.0930, 0.0360, 0.0220, 0.0160, 0.0200], [-0.1040, 0.0330, 0.0010, 0.0010, 0.0010]]
const ROWS := [1, 1, 1, 2, 2, 2, 2, 2, 1, 1, 1, 1]


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var fat: float = k.fat
	var shape: Array = SHAPE.map(func(f: Array) -> Array:
		var w := lerpf(1.0, fat, smoothstep(0.075, 0.0, f[0]))
		var h := lerpf(1.0, 0.5 + 0.5 * fat, smoothstep(0.06, 0.0, f[0]))
		return [f[0], f[1], f[2] * w * lerpf(1.0, fat, 0.35), f[3] * h, f[4] * h])
	var back := Color(k.back)
	var belly := Color(k.belly)
	var hand := Color(k.hand)
	var m := a.kit
	a.joint("body", HIP)
	a.joint("head", Vector3(0, 0.082, 0.040), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.020, 0.062, p.z))
	_clean(a, OFF, func() -> void:
		_skin(a, shape, ROWS, 16, func(u: float, _v: float, p: Vector3) -> Color:
			var up := Figure.up_of(u)
			var c := back.lightened(0.05 * smoothstep(0.4, 1.0, up)).lerp(belly, smoothstep(-0.22, -0.52, up))
			if k.has("stripe"):
				c = c.lerp(Color(k.stripe), 0.85 * smoothstep(0.30, 0.12, absf(up - 0.42)) * smoothstep(-0.06, 0.02, p.z))
			return c, 0.052))
	# The vocal sac, slack under the chin until it calls.
	a.joint("throat", Vector3(0, 0.074, 0.062), "head")
	m.glow = Figure.FACE
	_clean(a, OFF, func() -> void: a.kit.ball(Vector3(0, 0.0700, 0.062), Vector3(0.0340, 0.0140, 0.0290), belly.lerp(back, 0.06), 10, 6))
	# Face: a mouth from ear to ear, with a pale lip under it.
	a.on("head")
	var lip: float = k.lip_wide
	_clean(a, OFF, func() -> void:
		_mouth(a, shape, 0.028 if k.id == "white_lipped" else 0.044, 0.225 - lip * 5.5, 0.222 - lip * 8.0, lip, Color(k.lip), 4, 14))
	_mouth(a, shape, 0.046, 0.232, 0.234, 0.0009, back.darkened(0.45), 3, 12)
	for s: float in [-1.0, 1.0]:
		m.ball(_on(shape, 0.1050, 0.5 - s * 0.145), Vector3(0.0014, 0.0011, 0.0014), Figure.DARK, 5, 3)
		m.ball(_on(shape, 0.0400, 0.5 - s * 0.205, -0.0010), Vector3(0.0022, 0.0070, 0.0068), back.darkened(0.20), 8, 4)
		if k.has("ridge"):  # The fold of skin over the ear that makes it look so comfortable.
			m.tube([_on(shape, 0.060, 0.5 - s * 0.150, -0.002), _on(shape, 0.042, 0.5 - s * 0.140, 0.0002), _on(shape, 0.026, 0.5 - s * 0.180, 0.0002), _on(shape, 0.018, 0.5 - s * 0.225, -0.002)],
					[0.0030, 0.0058, 0.0056, 0.0024], back.lightened(0.04), 5, 5)
	_eyes(a, shape, k, back)
	m.glow = 0.0
	# Arms. The fingers have round pads.
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var thin := lerpf(1.0, fat, 0.7)
		var root := Vector3(s * ARM.x * lerpf(1.0, fat, 0.7), ARM.y, ARM.z)
		var elbow := root + Vector3(s * 0.022, -0.026, -0.012)
		var wrist := root + Vector3(s * 0.018, -0.0560, 0.018)
		a.joint("arm_" + side, root, "all")
		_clean(a, OFF, func() -> void:
			a.loft([root, elbow, wrist, wrist + Vector3(s * 0.002, -0.0050, 0.008)], [0.0155 * thin, 0.0125 * thin, 0.0082 * thin, Vector2(0.0092, 0.0042)],
					func(u: float, v: float, _p: Vector3) -> Color: return back.lerp(hand, maxf(0.75 * smoothstep(0.78, 0.95, v), 0.5 * smoothstep(0.1, 0.8, Figure.up_of(u)))), 7, 5, Vector3(1, 0, 0))
			_toes(a, wrist + Vector3(s * 0.002, -0.0055, 0.008), s, [-0.75, -0.15, 0.40, 1.0], [0.019, 0.023, 0.025, 0.021], hand, 0.0066, thin))
	# Hind legs, folded in three like a carpenter's rule.
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var thin := lerpf(1.0, fat, 0.9)
		var hip := Vector3(s * 0.026 * fat, 0.044, -0.070)
		var knee := Vector3(s * 0.080 * lerpf(1.0, fat, 0.6), 0.040, 0.004)
		var ankle := Vector3(s * 0.060 * lerpf(1.0, fat, 0.6), 0.0125, -0.074)
		var ball := Vector3(s * 0.076 * lerpf(1.0, fat, 0.6), 0.0065, -0.022)
		var paint := func(dark: float) -> Callable:
			return func(u: float, v: float, _p: Vector3) -> Color:
				return back.lerp(Color(k.thigh), dark * smoothstep(0.10, -0.35, Figure.up_of(u))).lerp(hand, 0.6 * smoothstep(0.80, 1.0, v) * (1.0 - dark))
		a.joint("leg_" + side, hip, "all")
		_clean(a, OFF, func() -> void: a.loft([hip, hip.lerp(knee, 0.5) + Vector3(s * 0.004, 0.004, 0), knee], [0.0205 * thin, 0.0215 * thin, 0.0120 * thin], paint.call(0.95), 7, 4))
		a.joint("shin_" + side, knee, "leg_" + side)
		_clean(a, OFF, func() -> void: a.loft([knee, knee.lerp(ankle, 0.42) + Vector3(s * 0.003, 0.0, 0), ankle], [0.0118 * thin, 0.0138 * thin, 0.0085 * thin], paint.call(0.6), 6, 4))
		a.joint("foot_" + side, ankle, "shin_" + side)
		_clean(a, OFF, func() -> void:
			a.loft([ankle, ball], [Vector2(0.0088, 0.0080) * thin, Vector2(0.0092, 0.0046)], back.lerp(hand, 0.35), 6, 1)
			_toes(a, ball, s, [-0.45, -0.10, 0.25, 0.60, 1.0], [0.022, 0.030, 0.037, 0.034, 0.025], hand, 0.0062, thin)
			a.sheet(8, 1, func(u: float, v: float) -> Vector3:  # Webbing, about half way.
				var x := u * 4.0
				var i := mini(int(x), 3)
				var turn: float = lerpf([-0.45, -0.10, 0.25, 0.60, 1.0][i], [-0.45, -0.10, 0.25, 0.60, 1.0][i + 1], x - i)
				var r := 0.016 * v * (1.0 - 0.30 * sin((x - i) * PI))
				return ball + Vector3(s * sin(turn) * r, -0.0015 - 0.0015 * v, cos(turn) * r), hand.lerp(back, 0.35)))


static func _toes(a: Animal, from: Vector3, s: float, turns: Array, longs: Array, color: Color, pad: float, thin: float) -> void:
	for i in turns.size():
		var d := Vector3(s * sin(turns[i]), 0, cos(turns[i]))
		var tip := Vector3(from.x, 0.0030, from.z) + d * float(longs[i])
		a.kit.tube([from, from.lerp(tip, 0.55) + Vector3(0, 0.0022, 0), tip], [0.0032 * thin, 0.0026 * thin, 0.0024 * thin], color, 3, 1)
		a.kit.ball(tip, Vector3(pad, 0.0030, pad) * lerpf(1.0, thin, 0.5), color.lightened(0.08), 6, 2)


## Big eyes on the corners of the head, each on a mound of skin, with a level pupil.
static func _eyes(a: Animal, shape: Array, k: Dictionary, back: Color) -> void:
	var m := a.kit
	var slim: bool = float(k.fat) < 0.9
	var size := 0.0148 if slim else 0.0135
	var eye := _on(shape, 0.0700, 0.345, -0.0050)
	var out := Vector3(0.86, 0.24, 0.45).normalized()
	for s: float in [-1.0, 1.0]:
		var at := Vector3(eye.x * s, eye.y, eye.z)
		var o := Vector3(out.x * s, out.y, out.z)
		m.ball(at - o * size * 0.24 + Vector3(0, size * 0.10, 0), size * 1.08, back.lightened(0.04), 8, 4)
	Face.eyes(a, eye, size * 1.22, {"lid": back.lightened(0.10), "iris": Color(k.eye), "white": Color(k.eye).lightened(0.3), "yaw": ABOUT.face.yaw, "pupil": 0.58})


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].whole))
	match what:
		"go", "run":  # Gathers itself, one long low leap with its legs out behind, and lands on its hands.
			var k := fposmod(a.way / float(ABOUT.stride), 1.0)
			var much := clampf(a.pace * 6.0, 0.0, 1.0)
			var air := clampf(k / 0.62, 0.0, 1.0)
			var up := Animal.arc(air) * much
			var out := smoothstep(0.0, 0.16, air) * smoothstep(0.92, 0.45, air) * much
			a.slide("all", Vector3(0, float(ABOUT.leap) * up * (1.2 if what == "run" else 1.0) + 0.055 * out * maxf(cos(air * PI), 0.0), 0))
			a.tilt("all", Vector3(-0.42 * cos(air * PI) * smoothstep(0.0, 0.10, air) * smoothstep(1.0, 0.86, air) * much, 0, 0))
			_kick(a, out)
			for s: float in [-1.0, 1.0]:
				var side := "l" if s < 0.0 else "r"
				var tuck := smoothstep(0.0, 0.15, air) * smoothstep(0.75, 0.5, air) * much
				var reach := smoothstep(0.5, 0.8, air) * smoothstep(1.0, 0.93, air) * much
				a.tilt("arm_" + side, Vector3(1.0 * tuck - 0.75 * reach, 0, 0))
			_rise(a, 0.10 * Animal.during(k, 0.62, 0.98, 0.10) * much)
		"habit":  # Calls, with its throat blown up like a balloon: a row of croaks, a wait, another row.
			var s := fposmod(t, 6.0)
			var row := Animal.during(s, 0.4, 4.6, 0.45)
			var croak := pow(0.5 + 0.5 * sin((s - 0.4) * TAU * 1.5 - 1.2), 0.6)
			_rise(a, -0.16 * row)
			a.tilt("head", Vector3(-0.10 * row, 0, 0))
			a.swell("throat", Vector3.ONE.lerp(Vector3(1.20 + 0.16 * croak, 2.05 + 0.75 * croak, 1.18 + 0.14 * croak), row))
			a.slide("throat", Vector3(0, -0.002, 0.004) * row)
			a.swell("body", Vector3(1.0 + 0.035 * row * (1.0 - croak), 1.0, 1.0))
		"gentle":  # Climbs up you a little, one hand after the other, and settles.
			var k := Animal.during(t, 0.0, 3.8, 0.7)
			_rise(a, -0.52 * k)
			a.tilt("head", Vector3(0.24 * k, 0, 0))
			a.watch("head", 0.35 * k)
			for s: float in [-1.0, 1.0]:
				var side := "l" if s < 0.0 else "r"
				var from := 0.35 if s > 0.0 else 1.15
				var up := Animal.during(t, from, 3.7, 0.55)
				var step := Animal.during(t, from, from + 0.75, 0.35)
				a.tilt("arm_" + side, Vector3(-0.85 * up - 0.55 * step, 0, 0))
			a.lids = 0.8 * Animal.during(t, 2.1, 3.2, 0.3)
			_throat(a)
		"sleep":  # Everything tucked under, and flat.
			a.shut = true
			a.slide("body", Vector3(0, -0.013, 0))
			_rise(a, 0.18)
			for s: float in [-1.0, 1.0]:
				var side := "l" if s < 0.0 else "r"
				a.swell("arm_" + side, Vector3(1.0, 0.62, 1.0))
				a.slide("arm_" + side, Vector3(-s * 0.008, -0.024, -0.010))
			a.breathe("body", 0.02, 0.2)
		_:
			_throat(a, 0.4 if what == "wary" else 1.0)
			if what == "wary":
				_rise(a, 0.12)
				a.watch("head", 0.4)
				return
			a.breathe("body", 0.010, 0.5)
			a.glance("head", 0.22, 3.4, 0.05)  # Frogs have hardly any neck.
			a.watch("head", 0.3 * a.ease_, 0.3)


## The quick flutter under a frog's chin, which comes and goes.
static func _throat(a: Animal, much := 1.0) -> void:
	var on := smoothstep(-0.3, 0.3, sin(a.clock * 0.9))
	a.swell("throat", Vector3(1.0, 1.0 + 0.16 * much * on * sin(a.clock * TAU * 2.6), 1.0))


## Leans the body back (below 0) or down from the hips, with the hands going along with the shoulders only as far as they must.
static func _rise(a: Animal, by: float) -> void:
	a.tilt("body", Vector3(by, 0, 0))
	var arm := ARM - HIP
	var to := Basis(Vector3.RIGHT, by) * arm - arm
	to.y = maxf(to.y, 0.0)
	for side: String in ["l", "r"]:
		a.slide("arm_" + side, to)


## Hind legs straight out behind, all the way at 1.
static func _kick(a: Animal, k: float) -> void:
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		a.tilt("leg_" + side, Vector3(0, s * 2.15 * k, 0))
		a.tilt("shin_" + side, Vector3(0, -s * 2.45 * k, 0))
		a.tilt("foot_" + side, Vector3(0, s * 2.75 * k, 0))


# --- The skin: one surface from nose to rump. ----------------------------------------------------------------------


## Draws a part whole.
static func _clean(_a: Animal, _off: Vector3, draw: Callable) -> void:
	draw.call()


static func _five(shape: Array, z: float) -> Array:
	var i := 0
	while i < shape.size() - 2 and z < shape[i + 1][0]:
		i += 1
	var k := clampf((shape[i][0] - z) / (shape[i][0] - shape[i + 1][0]), 0.0, 1.0)
	var out := [z]
	for n in range(1, 5):
		var b: float = shape[i][n]
		var c: float = shape[i + 1][n]
		var before: float = shape[maxi(i - 1, 0)][n]
		var after: float = shape[mini(i + 2, shape.size() - 1)][n]
		out.append(cubic_interpolate(b, c, before, after, k) if n == 1 else maxf(cubic_interpolate(b, c, before, after, k), minf(b, c)))
	return out


## A point on the skin: `u` is 0 along the belly, 0.25 and 0.75 at the sides and 0.5 along the back.
static func _on(shape: Array, z: float, u: float, proud := 0.0) -> Vector3:
	var f := _five(shape, z)
	var up := Figure.up_of(u)
	return Vector3(sin(u * TAU) * (f[2] + proud), f[1] + up * ((f[3] if up > 0.0 else f[4]) + proud), z)


## `each` is how many rows there are between one place and the next. The face is lit up from `face_z` forwards.
static func _skin(a: Animal, shape: Array, each: Array, nu: int, color: Callable, face_z: float) -> void:
	var rows := [shape[0][0]]
	for i in shape.size() - 1:
		for j in int(each[i]):
			rows.append(lerpf(shape[i][0], shape[i + 1][0], (j + 1.0) / each[i]))
	var first := a.kit.points.size()
	a.kit.surf(nu, rows.size() - 1, func(u: float, v: float) -> Vector3: return _on(shape, rows[roundi(v * (rows.size() - 1))], u), color, true)
	for i in range(first, a.kit.points.size()):
		a.kit.extras[i].y = lerpf(-2.02, Figure.FACE, smoothstep(face_z - 0.02, face_z, a.kit.points[i].z - a.kit.xf.origin.z))  # Between 0 and -2 means other things to the glaze.


## The line of the mouth, from one corner round the nose to the other, lying on the skin. `rise` lifts the corners.
static func _mouth(a: Animal, shape: Array, corner: float, u_side: float, u_back: float, thick: float, color: Color, sides := 3, rows := 16) -> void:
	var path := []
	for i in 11:
		var x := i / 5.0 - 1.0
		var z := lerpf(corner, shape[0][0] - 0.0006, sqrt(1.0 - x * x))
		var u := lerpf(u_side, u_back, absf(x) * absf(x))
		path.append(_on(shape, z, u if x > 0.0 else 1.0 - u, thick * 0.1))
	a.kit.tube(path, path.map(func(_p: Vector3) -> float: return thick), color, sides, rows)
