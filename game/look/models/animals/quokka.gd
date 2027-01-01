extends RefCounted
## A quokka: a small round wallaby with short round ears, full cheeks and a mouth that turns up at the ends.

const KINDS := [
	{"id": "brown", "name": "Brown", "back": "7b6552", "belly": "cdb89c", "face": "8f7661", "ear": "6b5646"},
	{"id": "grey", "name": "Grey-brown", "back": "75685b", "belly": "c4b6a2", "face": "8d7d6b", "ear": "594c43"},
	{"id": "ginger", "name": "Ginger", "back": "7f5d4c", "belly": "cfb89e", "face": "8f6b59", "ear": "684b3d"},
]
const ABOUT := {"size": 0.55, "coat": "fur", "speed": 1.5, "stride": 0.62, "gait": "hop", "hidden": ["leaf"],
	"face": {"yaw": 0.42, "smile": 0.10}}


static func build(a: Animal, kind: int) -> void:
	shape(a, KINDS[kind])


## The same animal in any colours. Those with a name (marram.gd, nettle.gd) are this and something of their own.
static func shape(a: Animal, k: Dictionary) -> void:
	var back := Color(k.back)
	var belly := Color(k.belly)
	var face := Color(k.face)
	var m := a.kit
	var coat := func(u: float, v: float, p: Vector3) -> Color:
		var c := belly.lerp(back, smoothstep(-0.62, 0.05, Figure.up_of(u) + 0.10 * sin(v * 17.0)))
		return c.darkened(0.10 * smoothstep(0.35, 1.0, Figure.up_of(u)) + 0.05 * sin(p.z * 40.0 + p.y * 31.0))
	# A pear, sat on its haunches: heavy behind and low, narrowing to the shoulders.
	a.joint("body", Vector3(0, 0.17, -0.08))
	a.loft([Vector3(0, 0.165, -0.170), Vector3(0, 0.190, -0.06), Vector3(0, 0.245, 0.05), Vector3(0, 0.305, 0.120)],
			[Vector2(0.125, 0.130), Vector2(0.168, 0.170), Vector2(0.135, 0.145), Vector2(0.090, 0.092)], coat, 14, 9)
	# Head: broad and round, with full cheeks and a short blunt muzzle.
	a.joint("head", Vector3(0, 0.33, 0.12), "body")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.392, 0.075), Vector3(0, 0.396, 0.160), Vector3(0, 0.378, 0.232), Vector3(0, 0.368, 0.272)],
			[Vector2(0.108, 0.104), Vector3(0.132, 0.108, 0.112), Vector3(0.100, 0.070, 0.082), Vector3(0.064, 0.044, 0.054)],
			func(u: float, v: float, _p: Vector3) -> Color: return belly.lerp(face, smoothstep(-0.70, 0.0, Figure.up_of(u))).darkened(0.16 * smoothstep(0.62, 0.95, v) * smoothstep(-0.1, 0.6, Figure.up_of(u))), 14, 8)
	m.ball(Vector3(0, 0.384, 0.312), Vector3(0.027, 0.019, 0.015), Figure.DARK, 7, 5)
	Face.mouth(a, Vector3(0, 0.355, 0.3205), [Vector3(0.018, 0.346, 0.316), Vector3(0.040, 0.351, 0.300), Vector3(0.062, 0.371, 0.272)], 0.0058, Color("4a3530"), Vector3(0.024, 0.021, 0.016))
	m.glow = 0.0
	for s: float in [-1.0, 1.0]:
		a.joint("ear_l" if s < 0 else "ear_r", Vector3(s * 0.078, 0.465, 0.120), "head")
		m.ball(Vector3(s * 0.096, 0.484, 0.112), Vector3(0.042, 0.040, 0.024), Color(k.ear), 8, 5)
		m.ball(Vector3(s * 0.098, 0.481, 0.126), Vector3(0.025, 0.025, 0.014), Color("c79a86"), 7, 4)
	a.on("head")
	Face.eyes(a, Vector3(0.063, 0.427, 0.206), 0.040, {"lid": face.lerp(back, 0.35), "iris": Color("7a4a2c"), "yaw": ABOUT.face.yaw})
	# Little hands, held together in front.
	for s: float in [-1.0, 1.0]:
		var arm := "arm_l" if s < 0 else "arm_r"
		a.joint(arm, Vector3(s * 0.076, 0.270, 0.115), "body")
		a.loft([Vector3(s * 0.082, 0.272, 0.110), Vector3(s * 0.074, 0.205, 0.160), Vector3(s * 0.036, 0.185, 0.210)], [0.032, 0.022, 0.017], back.lerp(belly, 0.3), 7, 5)
		m.ball(Vector3(s * 0.032, 0.184, 0.222), Vector3(0.018, 0.014, 0.017), Color("3d302b"), 6, 4)
	# What it is eating. Only there while it eats.
	a.joint("leaf", Vector3(0, 0.190, 0.232), "arm_r")
	a.sheet(3, 4, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.050 * sin(PI * clampf(v + 0.04, 0.0, 1.0)), 0.190 + v * 0.085, 0.232 + v * 0.030 - absf(u - 0.5) * 0.02), Color("7f9a45"))
	# Long hind feet, with a round thigh over each.
	for s: float in [-1.0, 1.0]:
		a.joint("leg_l" if s < 0 else "leg_r", Vector3(s * 0.115, 0.155, -0.075), "all")
		m.ball(Vector3(s * 0.128, 0.125, -0.045), Vector3(0.066, 0.108, 0.104), back.lerp(face, 0.35), 10, 6)
		a.loft([Vector3(s * 0.135, 0.030, -0.085), Vector3(s * 0.138, 0.026, 0.040), Vector3(s * 0.134, 0.020, 0.130)], [Vector2(0.032, 0.030), Vector2(0.032, 0.024), Vector2(0.027, 0.018)], Color("5a463a"), 7, 4)
	# A thin tail, for a wallaby, lying behind.
	var tail := [Vector3(0, 0.135, -0.235), Vector3(0, 0.050, -0.320), Vector3(0.015, 0.020, -0.415), Vector3(0.040, 0.016, -0.505)]
	a.bend("tail", tail, "body")
	a.loft(tail, [0.036, 0.024, 0.017, 0.009], back.darkened(0.12), 7, 7)


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go":  # Both feet together, and the tail a beat behind.
			var k := fposmod(a.way / ABOUT.stride, 1.0)
			var up := Animal.arc(clampf(k / 0.72, 0.0, 1.0))
			a.slide("all", Vector3(0, 0.13 * up, 0))
			a.tilt("body", Vector3(0.10 - 0.30 * sin(k * TAU), 0, 0))
			a.tilt("head", Vector3(-0.08 + 0.22 * sin(k * TAU), 0, 0))
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.75 * up - 0.45 * smoothstep(0.55, 0.75, k) * smoothstep(1.0, 0.85, k), 0, 0))
			a.curl("tail", Vector3(-0.9 * up + 0.2, 0, 0))
		"habit":  # Sits up with a leaf in both hands and chews, looking pleased.
			a.breathe()
			a.tilt("body", Vector3(-0.34, 0, 0))
			a.tilt("head", Vector3(0.30 + 0.035 * sin(a.clock * 21.0), 0, 0.05 * sin(a.clock * 1.3)))
			for arm: String in ["arm_l", "arm_r"]:
				a.tilt(arm, Vector3(-0.62 + 0.05 * sin(a.clock * 21.0), 0, 0))
			a.show_part("leaf")
		"drink":  # Down on both hands with its nose in the water, and up now and then to look about.
			var up := smoothstep(0.86, 0.92, fposmod(t / 3.4, 1.0)) * smoothstep(1.0, 0.95, fposmod(t / 3.4, 1.0))
			a.breathe()
			a.tilt("body", Vector3(0.42 * (1.0 - up), 0, 0))
			a.tilt("head", Vector3((0.42 + 0.05 * sin(a.clock * 15.0)) * (1.0 - up), 0, 0))
			for arm: String in ["arm_l", "arm_r"]:
				a.tilt(arm, Vector3(-0.75 * (1.0 - up), 0, 0))
			a.curl("tail", Vector3(-0.2, 0, 0))
		"gentle":  # Comes right up, tips its head and smiles at you.
			a.breathe()
			var k := Animal.during(t, 0.0, 3.6, 0.6)
			a.tilt("body", Vector3(-0.42 * k, 0, 0))
			a.tilt("head", Vector3(0.12 * k, 0, 0.32 * k * sin(t * 1.9)))
			a.watch("head", 0.5 * k)
			for ear: String in ["ear_l", "ear_r"]:
				a.tilt(ear, Vector3(0, 0, 0.18 * k * sin(t * 9.0)))
		"offers", "takes":  # One paw held out to somebody beside it, or theirs taken in it. The other stays where it is.
			a.breathe()
			var k := smoothstep(0.0, 0.7, t)
			var side := 1.0 if what == "offers" else -1.0
			var arm := "arm_r" if what == "offers" else "arm_l"
			a.tilt("body", Vector3(-0.10 * k, 0, 0))
			a.tilt(arm, Vector3((-0.95 if what == "offers" else -0.45) * k, 1.0 * side * k, 0))  # So that a small one's paw and a grown one's meet.
			a.swell(arm, Vector3.ONE.lerp(Vector3(1.1, 1.45, 1.45), k))
			a.watch("head", 0.5)
		"sleep":
			a.shut = true
			a.breathe("body", 0.03, 0.22)
			a.tilt("body", Vector3(0.16, 0, 0))
			a.tilt("head", Vector3(0.55, 0, 0.12))
		_:
			a.breathe()
			a.glance("head", 0.75, 2.4)
			a.watch("head", 0.6 * a.ease_)
			for ear: String in ["ear_l", "ear_r"]:
				a.tilt(ear, Vector3(0, 0.25 * a.chance(floorf(a.clock * 0.8)), 0))
	if a.holds_out > 0.0 and what in ["rest", "sleep", "gentle", ""]:
		a.tilt("arm_l", Vector3(-0.55, 0.0, -1.35) * a.holds_out)
