extends RefCounted
## A bandicoot: a round, coarse-haired body that is highest over the rump, a long pointed nose, small round ears, short front
## feet with strong claws for digging and long hind feet like a small kangaroo's. The barred ones have pale stripes over the
## rump and larger ears.

const KINDS := [
	{"id": "southern", "name": "Southern brown", "back": "7d6444", "belly": "ece0c4", "face": "8a7050", "nose": "b9917c", "tail": "5b4836", "bars": 0.0, "ears": 0.0},
	{"id": "quenda", "name": "Quenda", "back": "5f5140", "belly": "d8c8a6", "face": "6d5c48", "nose": "a07f70", "tail": "453a31", "bars": 0.0, "ears": 0.0},
	{"id": "long_nosed", "name": "Long-nosed", "back": "9a8265", "belly": "f4ecdc", "face": "a58d70", "nose": "cf9f8f", "tail": "8b7459", "bars": 0.0, "ears": 1.0},
	{"id": "barred", "name": "Eastern barred", "back": "8a7459", "belly": "f6f0e2", "face": "978066", "nose": "d3a596", "tail": "efe6d3", "bars": 1.0, "ears": 1.0},
]
const ABOUT := {"size": 0.42, "coat": "fur", "speed": 0.62, "stride": 0.22, "gait": "walk", "reach": 0.35}


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var back := Color(k.back)
	var belly := Color(k.belly)
	var face := Color(k.face)
	var nose := Color(k.nose)
	var pale := belly.lerp(back, 0.18)
	var m := a.kit
	a.joint("body", Vector3(0, 0.085, -0.055))
	a.joint("head", Vector3(0, 0.094, 0.082), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.055, 0.115, p.z))
	m.glow = lerpf(-2.0, Figure.FACE, 0.4)  # Between -1.5 and 0 it would shine blue at night.
	a.loft([Vector3(0, 0.082, -0.135), Vector3(0, 0.094, -0.095), Vector3(0, 0.098, -0.035), Vector3(0, 0.092, 0.025), Vector3(0, 0.092, 0.075), Vector3(0, 0.097, 0.110)],
			[Vector2(0.030, 0.032), Vector3(0.060, 0.060, 0.054), Vector3(0.067, 0.064, 0.058), Vector3(0.056, 0.052, 0.050), Vector3(0.042, 0.040, 0.040), Vector2(0.032, 0.030)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := back.darkened(0.10 * smoothstep(0.4, 1.0, up) + 0.07 * sin(p.z * 190.0 + u * 70.0) * sin(u * 90.0))
				if k.bars > 0.0 and up > -0.25:  # Three pale bands that run down over the rump.
					for at: float in [-0.105, -0.072, -0.040]:
						c = c.lerp(pale, 0.85 * smoothstep(0.011, 0.005, absf(p.z - at - 0.014 * (1.0 - up))))
				return belly.lerp(c, smoothstep(-0.50, -0.16, up)), 14, 20 if k.bars > 0.0 else 13)
	# The head is one long cone, and half of it is nose.
	a.on("head")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.096, 0.084), Vector3(0, 0.099, 0.116), Vector3(0, 0.092, 0.150), Vector3(0, 0.081, 0.188), Vector3(0, 0.073, 0.216), Vector3(0, 0.071, 0.228)],
			[Vector2(0.033, 0.031), Vector3(0.0365, 0.0330, 0.0320), Vector3(0.0260, 0.0225, 0.0240), Vector3(0.0140, 0.0125, 0.0145), Vector3(0.0092, 0.0085, 0.0090), Vector2(0.0070, 0.0065)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := back.lerp(face, smoothstep(0.05, 0.35, v)).lerp(nose, smoothstep(0.74, 0.94, v))
				return belly.lerp(c, smoothstep(-0.42, 0.0, up)), 14, 12)
	m.ball(Vector3(0, 0.0735, 0.2300), Vector3(0.0082, 0.0070, 0.0062), nose.darkened(0.30), 8, 5)
	m.glow = 0.0
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var from := Vector3(s * 0.010, 0.0765 - 0.003 * i, 0.205 - 0.007 * i)
			m.tube([from, from + Vector3(s * (0.030 + 0.004 * i), 0.006 - 0.008 * i, -0.004 - 0.008 * i)], [0.0010, 0.0004], Color("e8dfd0"), 3, 1)
		var tall := lerpf(0.017, 0.030, k.ears)
		a.joint("ear_l" if s < 0 else "ear_r", Vector3(s * 0.021, 0.124, 0.104), "head")
		var tip := Vector3(s * (0.027 + 0.20 * tall), 0.124 + tall, 0.100)
		m.ball(tip, Vector3(0.0130, tall, 0.0060), back.darkened(0.10), 9, 6)
		m.ball(tip + Vector3(s * 0.001, -0.001, 0.0045), Vector3(0.0092, tall * 0.78, 0.0036), Color("d9a18c").lerp(back, 0.22), 8, 5)
	a.on("head")
	a.eyes(Vector3(0.0275, 0.1070, 0.140), 0.0092, null, Vector3(0.80, 0.26, 0.52))
	for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		var s := -1.0 if leg.ends_with("l") else 1.0
		if leg[4] == "f":
			a.joint(leg, Vector3(s * 0.032, 0.070, 0.062), "body")
			a.loft([Vector3(s * 0.029, 0.078, 0.058), Vector3(s * 0.037, 0.042, 0.064), Vector3(s * 0.037, 0.012, 0.072)], [Vector2(0.020, 0.025), 0.0120, 0.0085], belly.lerp(back, 0.55), 7, 4, Vector3.RIGHT, 0.6)
			m.ball(Vector3(s * 0.037, 0.0075, 0.080), Vector3(0.0100, 0.0070, 0.0125), pale, 7, 4)
			for i in 3:
				var x := s * 0.037 + (i - 1) * 0.0068
				m.tube([Vector3(x, 0.0075, 0.088), Vector3(x, 0.0030, 0.105)], [0.0030, 0.0010], Color("e9dcc4"), 4, 1)
		else:
			a.joint(leg, Vector3(s * 0.044, 0.078, -0.072), "body")
			m.ball(Vector3(s * 0.046, 0.066, -0.064), Vector3(0.026, 0.044, 0.046), back.lerp(belly, 0.12), 9, 6)
			a.loft([Vector3(s * 0.052, 0.040, -0.082), Vector3(s * 0.054, 0.018, -0.098), Vector3(s * 0.054, 0.0095, -0.080), Vector3(s * 0.055, 0.0070, -0.030), Vector3(s * 0.055, 0.0045, -0.012)], [0.0160, 0.0105, Vector2(0.0110, 0.0085), Vector2(0.0095, 0.0062), Vector2(0.0040, 0.0032)], pale.lerp(back, 0.25), 7, 7, Vector3.RIGHT, 0.6)
	var tail := [Vector3(0, 0.082, -0.128), Vector3(0, 0.058, -0.165), Vector3(0.008, 0.040, -0.205), Vector3(0.022, 0.032, -0.245)]
	a.bend("tail", tail, "body")
	a.loft(tail, [0.0125, 0.0080, 0.0058, 0.0022], func(_u: float, v: float, _p: Vector3) -> Color: return back.lerp(Color(k.tail), smoothstep(0.05, 0.35, v)), 7, 7)


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":  # Quick and low, with a bound in the hind feet.
			a.usual(what, t)
			var k := a.way / ABOUT.stride * TAU
			a.slide("body", Vector3(0, 0.006 * absf(sin(k)), 0))
			a.tilt("body", Vector3(0.05 * sin(k * 2.0), 0, 0))
			a.tilt("head", Vector3(0.10, 0, 0))
		"habit":  # Digs with both front feet, puts its nose down the hole, and has a look round with whatever was in it.
			a.breathe()
			var s := fposmod(t, 6.4)
			var dig := Animal.during(s, 0.2, 2.4, 0.3)
			var down := Animal.during(s, 2.2, 4.2, 0.35)
			var chew := Animal.during(s, 4.2, 6.2, 0.35)
			a.tilt("body", Vector3(0.16 * dig + 0.26 * down - 0.05 * chew, 0.06 * sin(t * 1.3) * dig, 0))
			a.tilt("head", Vector3(0.22 * dig + 0.42 * down - 0.16 * chew + 0.05 * chew * sin(t * 20.0), 0.10 * down * sin(t * 5.0), 0))
			for i in 2:
				var stroke := sin(t * 17.0 + i * PI)
				var leg := "leg_fl" if i == 0 else "leg_fr"
				a.tilt(leg, Vector3(-0.30 + 0.55 * stroke, 0, 0) * dig + Vector3(-0.26 * down, 0, 0))
				a.slide(leg, Vector3(0, 0.006 * maxf(0.0, stroke) * dig, 0.006 * stroke * dig))
		"gentle":  # Up on its hind feet, nose working, to see who it is.
			a.breathe()
			var k := Animal.during(t, 0.0, 3.6, 0.6)
			a.tilt("body", Vector3(-0.50 * k, 0, 0))
			a.slide("body", Vector3(0, 0.012, 0) * k)
			a.tilt("head", Vector3(0.34 + 0.05 * sin(t * 13.0), 0.16 * sin(t * 1.7), 0) * k)
			for side in ["l", "r"]:
				a.tilt("leg_b" + side, Vector3(0.50 * k, 0, 0))
				a.slide("leg_b" + side, Vector3(0, -0.008, 0.004) * k)
				a.tilt("leg_f" + side, Vector3(0.55 * k, 0, 0))
			a.tilt("tail_1", Vector3(0.45 * k, 0, 0))
		"sleep":
			a.shut = true
			a.breathe("body", 0.03, 0.25)
			a.slide("body", Vector3(0, -0.032, 0))
			a.tilt("head", Vector3(0.62, 0.20, 0))
			for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
				a.slide(leg, Vector3(0, 0.014, 0))
				a.swell(leg, Vector3(1.0, 0.70, 1.0))
			a.curl("tail", Vector3(0, -0.7, 0))
		_:
			a.usual(what, t)
			a.tilt("head", Vector3(0.025 * sin(a.clock * 11.0) * Animal.during(fposmod(a.clock, 4.0), 0.5, 2.0, 0.3), 0, 0))  # The nose is never quite still.
			for i in 2:
				a.tilt("ear_l" if i == 0 else "ear_r", Vector3(0, 0.35 * a.chance(floorf(a.clock * 0.7) + i * 30.0), 0))
