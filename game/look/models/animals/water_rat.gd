extends RefCounted
## A rakali, called a water rat here: built like a small otter, with a blunt whiskery muzzle, ears folded small, webbed hind feet and
## a thick tail that ends in white. "swim" is in the water, whose surface is y = 0; the rest are on land.

const KINDS := [
	{"id": "brown", "name": "Dark brown, golden belly", "back": "5d4738", "belly": "dcbd88", "face": "664e3d", "muzzle": "7a6250", "tail": "3b2f2b", "white": 0.74},
	{"id": "grey", "name": "Grey-black, pale belly", "back": "5b5958", "belly": "e6dcc8", "face": "676463", "muzzle": "7f7a76", "tail": "2f2d33", "white": 0.78},
	{"id": "sandy", "name": "Sandy, orange belly", "back": "a89373", "belly": "cfa07a", "face": "b09a7b", "muzzle": "bda27e", "tail": "6a5340", "white": 0.80},
	{"id": "longtip", "name": "Black, long white tail", "back": "332f34", "belly": "b08462", "face": "3b363a", "muzzle": "4c4447", "tail": "28252a", "white": 0.46},
]
const ABOUT := {"size": 0.62, "coat": "fur", "speed": 0.60, "stride": 0.24, "gait": "walk", "reach": 0.4, "hidden": ["mussel"]}
const SKIN := Color("8d7468")
const SHELL := Color("56627a")


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var back := Color(k.back)
	var belly := Color(k.belly)
	var face := Color(k.face)
	var muzzle := Color(k.muzzle)
	var m := a.kit
	# Long and low, with heavier hips, and the neck nearly as thick as the head.
	a.joint("body", Vector3(0, 0.075, -0.075))
	a.joint("head", Vector3(0, 0.092, 0.118), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.085, 0.150, p.z))
	m.glow = lerpf(-2.0, Figure.FACE, 0.4)  # Between -1.5 and 0 it would shine blue at night.
	a.loft([Vector3(0, 0.066, -0.165), Vector3(0, 0.077, -0.105), Vector3(0, 0.080, -0.030), Vector3(0, 0.080, 0.045), Vector3(0, 0.088, 0.105), Vector3(0, 0.096, 0.150)],
			[Vector2(0.034, 0.032), Vector3(0.058, 0.054, 0.046), Vector3(0.060, 0.054, 0.046), Vector3(0.051, 0.044, 0.040), Vector3(0.042, 0.036, 0.036), Vector2(0.034, 0.030)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				return belly.lerp(back, smoothstep(-0.32, 0.10, up)).darkened(0.10 * smoothstep(0.5, 1.0, up) + 0.03 * sin(p.z * 80.0 + u * 30.0)), 14, 12)
	# Head: long, flat on top and blunt in front, eyes high up.
	a.on("head")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.095, 0.122), Vector3(0, 0.099, 0.160), Vector3(0, 0.095, 0.194), Vector3(0, 0.090, 0.221), Vector3(0, 0.088, 0.238)],
			[Vector2(0.034, 0.030), Vector3(0.0400, 0.031, 0.033), Vector3(0.0355, 0.0265, 0.030), Vector3(0.0295, 0.0215, 0.025), Vector3(0.0225, 0.0165, 0.019)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := back.lerp(face, smoothstep(0.1, 0.4, v)).lerp(muzzle, smoothstep(0.62, 0.88, v))
				return belly.lerp(c, smoothstep(-0.38, 0.05, up)), 14, 9)
	for s: float in [-1.0, 1.0]:  # Full whisker pads.
		m.ball(Vector3(s * 0.0145, 0.0820, 0.233), Vector3(0.0175, 0.0155, 0.0180), muzzle.lerp(belly, 0.25), 8, 5)
	m.ball(Vector3(0, 0.0985, 0.2505), Vector3(0.0092, 0.0068, 0.0065), Color("463539"), 8, 4)
	m.glow = 0.0
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var from := Vector3(s * (0.024 + 0.002 * i), 0.081 + 0.0035 * (i % 2), 0.243 - 0.005 * i)
			m.tube([from, from + Vector3(s * (0.036 + 0.004 * i), 0.012 - 0.008 * i, 0.010 - 0.013 * i)], [0.0011, 0.0004], Color("e8dfd0"), 3, 1)
	for s: float in [-1.0, 1.0]:
		a.joint("ear_l" if s < 0 else "ear_r", Vector3(s * 0.028, 0.118, 0.148), "head")
		m.ball(Vector3(s * 0.0315, 0.1220, 0.146), Vector3(0.0085, 0.0125, 0.0110), back.darkened(0.15), 8, 5)
		m.ball(Vector3(s * 0.0345, 0.1225, 0.151), Vector3(0.0065, 0.0085, 0.0085), SKIN.lerp(back, 0.35), 6, 3)
	a.on("head")
	a.eyes(Vector3(0.0290, 0.1140, 0.184), 0.0094, null, Vector3(0.74, 0.30, 0.60))
	# Small hands in front, long webbed paddles behind.
	for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		var s := -1.0 if leg.ends_with("l") else 1.0
		if leg[4] == "f":
			a.joint(leg, Vector3(s * 0.034, 0.070, 0.078), "body")
			a.loft([Vector3(s * 0.030, 0.076, 0.074), Vector3(s * 0.041, 0.040, 0.076), Vector3(s * 0.041, 0.012, 0.086)], [Vector2(0.021, 0.026), 0.0145, 0.0095], back.lerp(face, 0.5), 7, 4, Vector3.RIGHT, 0.6)
			m.ball(Vector3(s * 0.041, 0.0070, 0.097), Vector3(0.0115, 0.0068, 0.0155), SKIN, 7, 4)
			for i in 3:
				var x := s * 0.041 + (i - 1) * 0.0075
				m.tube([Vector3(x, 0.0065, 0.106), Vector3(x + (i - 1) * 0.003, 0.0035, 0.119)], [0.0036, 0.0014], SKIN, 3, 1)
		else:
			a.joint(leg, Vector3(s * 0.040, 0.070, -0.095), "body")
			m.ball(Vector3(s * 0.043, 0.060, -0.088), Vector3(0.026, 0.040, 0.044), back, 8, 5)
			a.loft([Vector3(s * 0.050, 0.044, -0.100), Vector3(s * 0.054, 0.018, -0.112), Vector3(s * 0.055, 0.010, -0.095)], [0.018, 0.0110, 0.0095], back.darkened(0.08), 6, 3, Vector3.RIGHT, 0.6)
			a.sheet(6, 3, func(u: float, v: float) -> Vector3:
				var x := u * 2.0 - 1.0
				var long := 0.076 * (1.0 - 0.10 * absf(sin(u * PI * 3.0)) * v) * (1.0 - 0.10 * x * x * v)
				return Vector3(s * (0.055 + 0.010 * v) + x * lerpf(0.009, 0.026, sqrt(v)), 0.0035 + (0.0125 - 0.006 * x * x) * (1.0 - 0.75 * v), -0.115 + v * long),
				func(u: float, v: float, _p: Vector3) -> Color: return SKIN.darkened(0.25 * absf(sin(u * PI * 3.0)) * v))
	# What it is opening. Two halves of a mussel, held in both hands.
	a.joint("mussel", Vector3(0, 0.022, 0.146), "body")
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(0, 0.022, 0.146 + s * 0.0072), Vector3(0.0270, 0.0165, 0.0075), SHELL, 9, 5)
	m.ball(Vector3(0, 0.0245, 0.146), Vector3(0.0225, 0.0150, 0.0050), Color("e0a56e"), 8, 4)
	# A tail as thick as a rope, with a white end.
	var tail := [Vector3(0, 0.064, -0.150), Vector3(0, 0.038, -0.230), Vector3(0.014, 0.016, -0.335), Vector3(0.046, 0.012, -0.455)]
	a.bend("tail", tail, "body")
	var dark := Color(k.tail)
	var from: float = k.white
	a.loft(tail, [0.029, 0.0205, 0.0155, 0.0080], func(_u: float, v: float, _p: Vector3) -> Color:
		return WHITE if v > from else back.lerp(dark, smoothstep(0.05, 0.3, v)), 8, 11)


const WHITE := Color("f4efe4")


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":  # Quick and low, back a little arched, tail held just clear.
			a.usual(what, t)
			var k := a.way / ABOUT.stride * TAU
			a.slide("body", Vector3(0, -0.006 + 0.004 * absf(sin(k)), 0))
			a.tilt("body", Vector3(0.03 + 0.025 * sin(k * 2.0), 0, 0))
			a.tilt("head", Vector3(0.04, 0, 0))
			a.curl("tail", Vector3(0.10, -0.30 * sin(k - 0.8), 0))
		"swim":  # Head, back and tail tip in a line on the water, and the hind feet doing the work.
			a.slide("all", Vector3(0, -0.092 + 0.003 * sin(a.clock * 2.3), 0))
			a.tilt("body", Vector3(-0.06, 0.05 * sin(a.clock * 6.0), 0))
			a.tilt("head", Vector3(-0.14, -0.05 * sin(a.clock * 6.0), 0))
			a.glance("head", 0.22, 3.0, 0.0)
			a.curl("tail", Vector3(0.42, 0, 0))
			a.ripple("tail", 0.13, 0.95)
			for i in 2:
				var kick := sin(a.clock * 6.0 + i * PI)
				a.tilt("leg_bl" if i == 0 else "leg_br", Vector3(1.05 + 0.60 * kick, 0, 0))
				a.slide("leg_bl" if i == 0 else "leg_br", Vector3(0, 0.012, 0))
				a.tilt("leg_fl" if i == 0 else "leg_fr", Vector3(1.15, 0, 0))
		"habit":  # Sits up and works at a mussel, turning it round, then has what is in it.
			a.breathe()
			var s := fposmod(t, 6.0)
			var pry := Animal.during(s, 0.3, 3.4, 0.3)
			var eat := Animal.during(s, 3.2, 5.9, 0.4)
			_sit(a, 1.0)
			a.tilt("head", Vector3(-0.08 * pry + 0.16 * eat + 0.05 * eat * sin(t * 19.0), 0.16 * pry * sin(t * 2.4), 0.14 * pry * sin(t * 2.4)))
			for i in 2:
				a.tilt("leg_fl" if i == 0 else "leg_fr", Vector3(0.27 - 0.33 * eat + 0.06 * pry * sin(t * 11.0 + i * PI), 0, 0))
			a.slide("mussel", Vector3(0, 0.003, -0.022).lerp(Vector3(0, -0.002, 0.004), eat))
			a.tilt("mussel", Vector3(0.20 * sin(t * 2.4), 0, 0.30 * sin(t * 5.5)) * pry)
			a.show_part("mussel")
		"gentle":  # Sits up facing you and washes its whiskers with both hands.
			a.breathe()
			var k := Animal.during(t, 0.0, 3.6, 0.6)
			var wash := sin(t * 10.0) * smoothstep(0.5, 0.9, t)
			_sit(a, k)
			a.tilt("head", Vector3(0.14 + 0.07 * wash, 0.10 * sin(t * 2.2), 0.08 * sin(t * 2.2)) * k)
			for i in 2:
				var side := -1.0 if i == 0 else 1.0
				a.tilt("leg_fl" if i == 0 else "leg_fr", Vector3((-0.16 + 0.16 * wash) * k, 0, 0))
				a.slide("leg_fl" if i == 0 else "leg_fr", Vector3(0, 0.004, 0.012) * k)
		"sleep":
			a.shut = true
			a.breathe("body", 0.03, 0.25)
			a.slide("body", Vector3(0, -0.030, 0))
			for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
				a.slide(leg, Vector3(0, 0.012, 0))
				a.swell(leg, Vector3(1.0, 0.72, 1.0))
			a.tilt("body", Vector3(0, 0.15, 0))
			a.tilt("head", Vector3(0.16, 0.75, 0))
			a.tilt("tail_1", Vector3(0.14, 0, 0))
			a.curl("tail", Vector3(0, -2.6, 0))
		_:
			a.usual(what, t)
			a.curl("tail", Vector3(0, 0.35 * a.chance(floorf(a.clock * 0.35)), 0))
			for i in 2:
				a.tilt("ear_l" if i == 0 else "ear_r", Vector3(0, 0.3 * a.chance(floorf(a.clock * 0.7) + i * 30.0), 0))


const HIP := Vector3(0, 0.075, -0.075)


## Up on its haunches with both hands in front of its chest. The feet and the tail stay on the ground.
static func _sit(a: Animal, k: float) -> void:
	var lean := -0.92 * k
	var up := Vector3(0, 0.022, -0.005) * k
	a.tilt("body", Vector3(lean, 0, 0))
	a.slide("body", up)
	a.tilt("head", Vector3(0.86 * k, 0, 0))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_plant(a, "leg_bl" if i == 0 else "leg_br", Vector3(side * 0.040, 0.070, -0.095), lean, up, Vector3(0, 0, 0.020) * k)
		a.tilt("leg_fl" if i == 0 else "leg_fr", Vector3(-0.42 * k, 0, -side * 0.34 * k))
	_plant(a, "tail_1", Vector3(0, 0.064, -0.150), lean, up, Vector3(0, -0.026, 0.010) * k)
	a.tilt("tail_1", Vector3(0.22 * k, 0, 0))
	a.tilt("tail_2", Vector3(0, -0.45 * k, 0))


## Holds a joint of the body where it stands on the ground, `off` from there, while the body leans back about the hips.
static func _plant(a: Animal, called: String, hinge: Vector3, lean: float, up: Vector3, off: Vector3) -> void:
	a.slide(called, Basis(Vector3.RIGHT, -lean) * (hinge + off - HIP - up) - (hinge - HIP))
	a.tilt(called, Vector3(-lean, 0, 0))
