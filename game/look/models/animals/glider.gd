extends RefCounted
## A sugar glider: a possum small enough for a teacup, all eyes, with a black stripe from its nose down its back and a loose
## fold of skin along each side. In the air the fold is a square sheet between its wrists and ankles. That sheet, with the
## stretched limbs in it, is on wing_l and wing_r, and the ordinary legs are put away meanwhile.

const KINDS := [
	{"id": "grey", "name": "Grey", "back": "8b8e94", "belly": "ece2cd", "stripe": "2b262b", "ear": "a08f8a", "tail": "8f9094", "end": "332d32"},
	{"id": "white_tip", "name": "White-tipped", "back": "7f766f", "belly": "eadcc0", "stripe": "2f2826", "ear": "a08a80", "tail": "857b74", "end": "4a4140", "tip": "f4efe4"},
	{"id": "tawny", "name": "Tawny", "back": "a38a6c", "belly": "efdcb4", "stripe": "4b3529", "ear": "b89478", "tail": "a88862", "end": "5b4232"},
	{"id": "squirrel", "name": "Squirrel glider", "back": "9ba2ab", "belly": "fbf8f2", "stripe": "24202a", "ear": "a39a9a", "tail": "7f828a", "end": "24202a", "brush": 1.45, "whole": 1.25},
	{"id": "pale", "name": "Pale", "back": "e3dac8", "belly": "f4efe4", "stripe": "b7a58e", "ear": "e2bfae", "tail": "e6ddcb", "end": "d3c6b0"},
]
const ABOUT := {"size": 0.24, "coat": "fur", "speed": 0.7, "stride": 0.19, "gait": "walk", "perch": true, "reach": 0.3}

const SOFT := -2.51  ## For kit.glow: half the gloss, and none of the clay's specks, which are as wide as its tail.

const TRUNK := [Vector3(0, 0.052, -0.085), Vector3(0, 0.059, -0.035), Vector3(0, 0.060, 0.020), Vector3(0, 0.073, 0.062)]
const GIRTH := [Vector2(0.037, 0.035), Vector2(0.050, 0.047), Vector2(0.043, 0.042), Vector2(0.034, 0.034)]
const SKULL := [Vector3(0, 0.091, 0.052), Vector3(0, 0.097, 0.081), Vector3(0, 0.090, 0.110), Vector3(0, 0.085, 0.127)]
const FACE := [Vector2(0.032, 0.030), Vector2(0.041, 0.036), Vector2(0.026, 0.022), Vector2(0.013, 0.012)]


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var back := Color(k.back)
	var belly := Color(k.belly)
	var stripe := Color(k.stripe)
	var pink := Color("dba698")
	var m := a.kit
	m.glow = SOFT
	a.joint("body", Vector3(0, 0.048, -0.060))
	a.loft(TRUNK, GIRTH, func(u: float, _v: float, p: Vector3) -> Color:
		return belly.lerp(back, smoothstep(-0.60, -0.15, Figure.up_of(u))).lightened(0.03 * sin(p.z * 210.0) * sin(p.x * 170.0) + 0.02), 14, 7)
	var line := []
	for i in 5:
		line.append(_on_skin(TRUNK, GIRTH, lerpf(1.0, 0.22, i / 4.0)))
	a.loft(line, [Vector2(0.008, 0.0032), Vector2(0.0085, 0.0038), Vector2(0.008, 0.0038), Vector2(0.006, 0.0035), Vector2(0.002, 0.002)], stripe, 4, 5)
	# The skin it flies with, put away: a soft fold from elbow to knee with a pale edge.
	for s: float in [-1.0, 1.0]:
		a.loft([Vector3(s * 0.036, 0.046, 0.045), Vector3(s * 0.047, 0.040, 0.000), Vector3(s * 0.048, 0.040, -0.045)], [Vector2(0.005, 0.009), Vector2(0.009, 0.014), Vector2(0.006, 0.010)],
				func(u: float, _v: float, _p: Vector3) -> Color: return belly.lerp(back.lerp(stripe, 0.55), smoothstep(-0.6, 0.1, Figure.up_of(u))), 6, 3)
	# Head: a wide mouse of a face.
	a.joint("head", Vector3(0, 0.082, 0.052), "body")
	m.glow = Figure.FACE
	a.loft(SKULL, FACE, func(u: float, _v: float, p: Vector3) -> Color:
		var up := Figure.up_of(u)
		var c := belly.lerp(back, smoothstep(-0.55, -0.10, up))
		var eye := Vector2(p.z - 0.099, p.y - 0.104).length()  # Dark round the eyes and pale on the cheeks.
		c = c.lerp(stripe, 0.6 * smoothstep(0.021, 0.012, eye) * smoothstep(0.012, 0.020, absf(p.x)))
		return c.lerp(pink, 0.5 * smoothstep(0.120, 0.134, p.z)), 14, 8)
	line = []
	for i in 5:
		line.append(_on_skin(SKULL, FACE, lerpf(0.90, 0.0, i / 4.0)))
	a.loft(line, [Vector2(0.0025, 0.002), Vector2(0.0050, 0.0035), Vector2(0.0085, 0.0040), Vector2(0.0085, 0.0040), Vector2(0.0075, 0.0035)], stripe, 4, 5)
	a.loft([Vector3(0, 0.1225, 0.0540), Vector3(0, 0.1165, 0.0385), Vector3(0, 0.1070, 0.0300), Vector3(0, 0.1025, 0.0190)], [Vector2(0.0078, 0.0034), Vector2(0.0080, 0.0040), Vector2(0.0082, 0.0040), Vector2(0.0080, 0.0036)], stripe, 4, 3)  # Over the nape, so that it is one line.
	m.ball(Vector3(0, 0.087, 0.1385), Vector3(0.0075, 0.0055, 0.005), Color("cf8f86"), 6, 4)
	m.tube([Vector3(-0.012, 0.0790, 0.1260), Vector3(-0.005, 0.0745, 0.1360), Vector3(0, 0.0770, 0.1385), Vector3(0.005, 0.0745, 0.1360), Vector3(0.012, 0.0790, 0.1260)], [0.0009, 0.0013, 0.0013, 0.0013, 0.0009], Color("5a3f38"), 4, 5)
	m.glow = SOFT
	for s: float in [-1.0, 1.0]:
		a.joint("ear_l" if s < 0 else "ear_r", Vector3(s * 0.027, 0.119, 0.070), "head")
		a.loft([Vector3(s * 0.025, 0.115, 0.069), Vector3(s * 0.040, 0.136, 0.067), Vector3(s * 0.049, 0.154, 0.064)], [Vector2(0.012, 0.0050), Vector2(0.0170, 0.0050), Vector2(0.0085, 0.0035)], Color(k.ear).lerp(stripe, 0.18), 7, 3)
		a.loft([Vector3(s * 0.028, 0.120, 0.0735), Vector3(s * 0.041, 0.136, 0.0715), Vector3(s * 0.048, 0.149, 0.0675)], [Vector2(0.008, 0.0025), Vector2(0.0120, 0.0025), Vector2(0.0060, 0.0020)], pink, 5, 2)
	a.on("head")
	a.eyes(Vector3(0.0295, 0.1045, 0.0985), 0.0128, null, Vector3(0.66, 0.20, 0.72))
	# Quick small legs with pink hands.
	for s: float in [-1.0, 1.0]:
		a.joint("leg_fl" if s < 0 else "leg_fr", Vector3(s * 0.026, 0.062, 0.050), "body")
		a.loft([Vector3(s * 0.027, 0.062, 0.050), Vector3(s * 0.038, 0.034, 0.047), Vector3(s * 0.035, 0.010, 0.058)], [0.017, 0.0125, 0.0070], func(_u: float, v: float, _p: Vector3) -> Color: return back.lerp(pink, smoothstep(0.70, 0.90, v)), 6, 4)
		m.ball(Vector3(s * 0.035, 0.0065, 0.066), Vector3(0.0095, 0.0060, 0.0130), pink, 6, 3)
		a.joint("leg_bl" if s < 0 else "leg_br", Vector3(s * 0.034, 0.050, -0.055), "all")
		m.ball(Vector3(s * 0.037, 0.037, -0.050), Vector3(0.021, 0.031, 0.034), back, 8, 5)
		a.loft([Vector3(s * 0.041, 0.016, -0.060), Vector3(s * 0.043, 0.007, -0.040), Vector3(s * 0.045, 0.006, -0.012)], [Vector2(0.010, 0.010), Vector2(0.0095, 0.0070), Vector2(0.0095, 0.0055)], func(_u: float, v: float, _p: Vector3) -> Color: return back.lerp(pink, smoothstep(0.15, 0.45, v)), 6, 3)
	# In the air: limbs held straight out and the skin stretched square between them.
	for s: float in [-1.0, 1.0]:
		a.joint("wing_l" if s < 0 else "wing_r", Vector3(s * 0.020, 0.058, 0.0), "body")
		var wrist := Vector3(s * 0.150, 0.074, 0.098)
		var ankle := Vector3(s * 0.132, 0.066, -0.118)
		for over: float in [1.0, 0.0]:  # Grey above with a dark border and a pale hem, and cream below.
			a.sheet(5, 5, func(u: float, v: float) -> Vector3:
				var near_ := Vector3(s * 0.022, 0.058, 0.066).lerp(Vector3(s * 0.022, 0.050, -0.088), v)
				var far_ := wrist.lerp(ankle, v) - Vector3(s * 0.022 * sin(v * PI), 0, 0)
				return near_.lerp(far_, u) + Vector3(0, 0.017 * sin(u * PI) * sin(v * PI) + 0.0035 * (over - 1.0), 0),
				func(u: float, _v: float, _p: Vector3) -> Color: return belly if over < 0.5 else back.lerp(stripe, 0.7 * smoothstep(0.45, 0.80, u)).lerp(belly, smoothstep(0.86, 1.0, u)))
		var skin := func(_u: float, v: float, _p: Vector3) -> Color: return back.lerp(pink, smoothstep(0.80, 0.92, v))
		a.loft([Vector3(s * 0.022, 0.062, 0.058), Vector3(s * 0.090, 0.069, 0.084), wrist], [0.014, 0.010, 0.0060], skin, 5, 3)
		a.loft([Vector3(s * 0.022, 0.052, -0.076), Vector3(s * 0.080, 0.062, -0.102), ankle], [0.020, 0.012, 0.0065], skin, 5, 3)
		m.ball(wrist + Vector3(s * 0.010, 0.001, 0.005), Vector3(0.0130, 0.0045, 0.0110), pink, 6, 3)
		m.ball(ankle + Vector3(s * 0.010, 0.001, -0.005), Vector3(0.0130, 0.0045, 0.0110), pink, 6, 3)
	# As much tail again as there is glider.
	var tail := [Vector3(0, 0.055, -0.104), Vector3(0, 0.042, -0.172), Vector3(0, 0.033, -0.240), Vector3(0, 0.030, -0.308), Vector3(0, 0.032, -0.372)]
	var brush: float = k.get("brush", 1.0)
	a.bend("tail", tail, "body")
	a.loft(tail, [0.0135, 0.0190 * brush, 0.0205 * brush, 0.0190 * brush, 0.0110 * brush], func(_u: float, v: float, _p: Vector3) -> Color:
		var c := back.lerp(Color(k.tail), smoothstep(0.05, 0.25, v)).lerp(Color(k.end), smoothstep(0.42, 0.80, v))
		return c.lerp(Color(k.tip), smoothstep(0.76, 0.81, v)) if k.has("tip") else c, 7, 11)


## The middle of the back of a loft, `t` along it.
static func _on_skin(path: Array, sizes: Array, t: float) -> Vector3:
	var x := clampf(t, 0.0, 1.0) * (path.size() - 1)
	var i := mini(int(x), path.size() - 2)
	var last := path.size() - 1
	var a: Vector3 = path[i]
	var b: Vector3 = path[i + 1]
	var before: Vector3 = path[i - 1] if i > 0 else a * 2.0 - b
	var after: Vector3 = path[i + 2] if i + 2 <= last else b * 2.0 - a
	var r := (sizes[i] as Vector2).cubic_interpolate(sizes[i + 1], sizes[maxi(i - 1, 0)], sizes[mini(i + 2, last)], x - i)
	return a.cubic_interpolate(b, before, after, x - i) + (b - a).normalized().cross(Vector3.RIGHT) * (r.y + 0.0012)


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("whole", 1.0)))
	match what:
		"fly":  # A level glide. No beating: it steers with its tail and by dropping one arm.
			a.open_wings(1.0)
			for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
				a.swell(leg, Vector3.ONE * 0.001)
			var lean := 0.10 * sin(a.clock * 1.3) + 0.05 * sin(a.clock * 2.9)
			a.tilt("body", Vector3(clampf(-a.climb * 0.25, -0.35, 0.35), 0, lean))
			a.tilt("head", Vector3(-0.16, -lean * 0.6, -lean * 0.7))
			for s: float in [-1.0, 1.0]:
				a.tilt("wing_l" if s < 0 else "wing_r", Vector3(0, 0, s * (0.05 + 0.02 * sin(a.clock * 9.0 + s))))
			a.curl("tail", Vector3(0.10, -lean * 4.0, 0))
			a.ripple("tail", 0.035, 0.9)
		"go", "run":
			a.usual(what, t)
			a.curl("tail", Vector3(0.22 + 0.10 * sin(a.way / ABOUT.stride * TAU), 0, 0))
		"habit":  # Sits up with its tail round in front, holds it in both hands and combs it with its teeth.
			a.open_wings(0.0)
			a.breathe("body", 0.02, 0.8)
			var work := smoothstep(-0.5, -0.1, sin(t * 1.25 + 0.7))
			var nibble := sin(t * 19.0) * work
			a.tilt("body", Vector3(-0.72, 0, 0))
			a.tilt("head", Vector3(0.62 + 0.38 * work + 0.05 * nibble, 0.12 * sin(t * 1.6) * work, 0))
			a.glance("head", 0.6 * (1.0 - work), 1.1)
			for s: float in [-1.0, 1.0]:
				a.tilt("leg_fl" if s < 0 else "leg_fr", Vector3(0.04 + 0.08 * nibble * s, -s * 0.32, 0))
			a.slide("tail_1", Vector3(0, 0.026, 0))
			a.tilt("tail_1", Vector3(-0.20, -1.70, 0))  # Out past the knee, forward, and up into its hands.
			a.tilt("tail_2", Vector3(-0.35, -1.04, 0))
			a.tilt("tail_3", Vector3(-0.03, -0.68, 0))
			a.tilt("tail_4", Vector3(-0.07 + 0.05 * nibble, -0.56, 0))
		"gentle":  # Looks, all eyes, and takes one small jump nearer. Then it thinks better of it.
			a.open_wings(0.0)
			a.breathe("body", 0.02, 0.9)
			var k := Animal.during(t, 0.0, 3.8, 0.4)
			var there := clampf((t - 0.9) / 0.32, 0.0, 1.0)
			var home := clampf((t - 3.0) / 0.32, 0.0, 1.0)
			var up := Animal.arc(there) + Animal.arc(home)
			var crouch := Animal.during(t, 0.55, 0.92, 0.16) + Animal.during(t, 1.18, 1.5, 0.12)
			a.slide("all", Vector3(0, 0.050 * up, 0.15 * (there - home)))
			a.slide("body", Vector3(0, -0.008 * crouch, 0))
			a.tilt("body", Vector3(-0.10 * k - 0.22 * up, 0, 0))
			a.watch("head", 0.7 * k)
			a.tilt("head", Vector3(-0.05 * k, 0, 0.30 * Animal.during(t, 1.5, 2.8, 0.25)))
			a.swell("eyes", Vector3.ONE * (1.0 + 0.10 * k))
			for s: float in [-1.0, 1.0]:
				a.tilt("leg_fl" if s < 0 else "leg_fr", Vector3(0.10 * k - 0.80 * up, 0, 0))
				a.tilt("leg_bl" if s < 0 else "leg_br", Vector3(0.75 * up, 0, 0))
			a.curl("tail", Vector3(0.35 * k + 0.25 * up, 0, 0))
		"sleep":  # A small ball with its tail over its nose.
			a.shut = true
			a.open_wings(0.0)
			a.breathe("body", 0.035, 0.3)
			a.slide("body", Vector3(0, -0.012, 0))
			a.tilt("head", Vector3(0.40, 0.30, 0.10))
			for leg: String in ["leg_fl", "leg_fr"]:
				a.tilt(leg, Vector3(-0.65, 0, 0))
			for ear: String in ["ear_l", "ear_r"]:
				a.tilt(ear, Vector3(-0.6, 0, 0))
			a.tilt("tail_1", Vector3(0.15, -1.05, 0))
			a.tilt("tail_2", Vector3(0.05, -1.05, 0))
			a.tilt("tail_3", Vector3(0, -0.75, 0))
			a.tilt("tail_4", Vector3(0, -0.85, 0))
		_:
			a.usual(what, t)
			for ear: String in ["ear_l", "ear_r"]:
				a.tilt(ear, Vector3(0, 0.40 * a.chance(floorf(a.clock * 1.3) + (0.5 if ear == "ear_l" else 0.0)), 0))
