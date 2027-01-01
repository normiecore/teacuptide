extends RefCounted
## A possum: a brushtail, cat-sized, with tall ears, a pointed face, a pink nose and a tail like a bottle brush. One of its
## colourings is the ringtail, its smaller cousin: short ears, rusty legs and a thin tail with a white end.

const KINDS := [
	{"id": "silver", "name": "Silver-grey brushtail", "back": "8f8d8b", "belly": "e2d9c6", "face": "a19d98", "snout": "6f6763", "limb": "85817e", "hand": "a98c82", "ear": "8a8582", "tail": "2d282c", "root": "7b7775", "chest": "b98a63"},
	{"id": "coppery", "name": "Coppery brushtail", "back": "865f4c", "belly": "cfab88", "face": "94705a", "snout": "6f4d3f", "limb": "7f5a49", "hand": "8b6a5e", "ear": "8a5a45", "tail": "543429", "root": "835c4a", "chest": "bd8357"},
	{"id": "black", "name": "Black brushtail", "back": "39312f", "belly": "75675b", "face": "453b38", "snout": "302928", "limb": "352d2c", "hand": "7a625b", "ear": "423836", "tail": "272124", "root": "332b2a", "chest": "84654f"},
	{"id": "ringtail", "name": "White-tipped ringtail", "back": "7c6f66", "belly": "f1e9dc", "face": "8b7b6f", "snout": "85705f", "limb": "966b52", "hand": "b99486", "ear": "8b7568", "tail": "6b5a50", "root": "8a6a56", "tip": "f4efe4"},
	{"id": "golden", "name": "Golden brushtail", "back": "d9be90", "belly": "f3e8cf", "face": "e0c8a0", "snout": "d2b48e", "limb": "d5b88c", "hand": "dcae9e", "ear": "dcc09a", "tail": "c79f70", "root": "d5b887", "chest": "cda273"},
]
const ABOUT := {"size": 0.46, "coat": "fur", "speed": 0.55, "stride": 0.34, "gait": "walk", "perch": true, "hidden": ["fruit"],
	"face": {"yaw": 0.50, "top": 0.14, "low": -0.10, "slant": 0.05}}


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var ring: bool = k.id == "ringtail"
	var back := Color(k.back)
	var belly := Color(k.belly)
	var face := Color(k.face)
	var limb := Color(k.limb)
	var hand := Color(k.hand)
	var m := a.kit
	# Low in front and round behind, the back one arch.
	a.joint("body", Vector3(0, 0.105, -0.120))
	a.loft([Vector3(0, 0.125, -0.175), Vector3(0, 0.148, -0.090), Vector3(0, 0.148, 0.015), Vector3(0, 0.168, 0.105)],
			[Vector2(0.080, 0.076), Vector2(0.108, 0.104), Vector2(0.096, 0.097), Vector2(0.071, 0.071)],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := belly.lerp(back, smoothstep(-0.65, -0.10, up)).darkened(0.12 * smoothstep(0.6, 1.0, up))
				if k.has("chest"):  # Rusty on the breast, from the gland it marks its trees with.
					c = c.lerp(Color(k.chest), 0.7 * smoothstep(-0.6, -0.9, up) * smoothstep(0.66, 0.85, v))
				return c.lightened(0.04 + 0.04 * sin(p.z * 110.0) * sin(p.x * 90.0)), 14, 9)
	# A long face, narrowing to a pink nose.
	a.joint("head", Vector3(0, 0.185, 0.095), "body")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.208, 0.085), Vector3(0, 0.218, 0.140), Vector3(0, 0.206, 0.193), Vector3(0, 0.195, 0.226)],
			[Vector2(0.062, 0.058), Vector2(0.077, 0.066), Vector3(0.058, 0.045, 0.046), Vector3(0.033, 0.025, 0.029)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := face.lerp(Color(k.snout), smoothstep(0.185, 0.215, p.z) * smoothstep(-0.35, 0.05, up))
				if ring:  # Pale under the eye.
					c = c.lerp(belly, 0.7 * smoothstep(0.35, 0.0, absf(up + 0.05)) * smoothstep(0.03, 0.0, absf(p.z - 0.168)))
				return belly.lerp(c, smoothstep(-0.70, -0.30, up)), 16, 10)
	m.ball(Vector3(0, 0.203, 0.249), Vector3(0.0175, 0.012, 0.010), Color("d39a90") if k.id != "black" else Color("a87770"), 7, 5)
	Face.mouth(a, Vector3(0, 0.1835, 0.2545), [Vector3(0.012, 0.1765, 0.249), Vector3(0.026, 0.1800, 0.234), Vector3(0.037, 0.1900, 0.217)], 0.0032, Color("4a3530"), Vector3(0.014, 0.011, 0.010))
	m.glow = 0.0
	var tall := 0.62 if ring else 1.0
	for s: float in [-1.0, 1.0]:
		a.joint("ear_l" if s < 0 else "ear_r", Vector3(s * 0.050, 0.262, 0.118), "head")
		a.loft([Vector3(s * 0.046, 0.254, 0.116), Vector3(s * 0.070, 0.254 + 0.036 * tall, 0.114), Vector3(s * 0.086, 0.254 + 0.070 * tall, 0.110)],
				[Vector2(0.024, 0.011), Vector2(0.032, 0.011), Vector2(0.017, 0.007)], Color(k.ear), 7, 3)
		a.loft([Vector3(s * 0.051, 0.262, 0.126), Vector3(s * 0.071, 0.256 + 0.036 * tall, 0.1235), Vector3(s * 0.084, 0.254 + 0.062 * tall, 0.117)],
				[Vector2(0.015, 0.005), Vector2(0.023, 0.005), Vector2(0.011, 0.004)], Color("d8a898") if k.id != "black" else Color("a37d74"), 6, 3)
		if ring:  # A white patch behind each ear.
			m.ball(Vector3(s * 0.062, 0.254, 0.103), Vector3(0.018, 0.016, 0.009), Color("f4efe4"), 7, 4)
	a.on("head")
	Face.eyes(a, Vector3(0.0425, 0.2350, 0.1700), 0.0265, {"lid": face.darkened(0.08), "iris": Color("6b4429"), "yaw": ABOUT.face.yaw, "pupil": 0.74})
	# Front legs with elbows, for washing and for holding things.
	for s: float in [-1.0, 1.0]:
		var leg := "leg_fl" if s < 0 else "leg_fr"
		var fore := "fore_l" if s < 0 else "fore_r"
		a.joint(leg, Vector3(s * 0.050, 0.150, 0.080), "body")
		a.joint(fore, Vector3(s * 0.066, 0.082, 0.070), leg)
		a.share(leg, fore, func(p: Vector3) -> float: return smoothstep(0.100, 0.066, p.y))
		a.loft([Vector3(s * 0.050, 0.155, 0.075), Vector3(s * 0.066, 0.084, 0.072), Vector3(s * 0.062, 0.022, 0.092)], [0.044, 0.032, 0.019],
				func(_u: float, v: float, _p: Vector3) -> Color: return limb.lerp(hand, smoothstep(0.78, 0.92, v)), 7, 7)
		a.on(fore)
		m.ball(Vector3(s * 0.062, 0.013, 0.104), Vector3(0.018, 0.012, 0.024), hand, 7, 4)
		for i in 3:
			m.ball(Vector3(s * 0.062 + (i - 1) * 0.011, 0.009, 0.126), Vector3(0.0052, 0.0060, 0.012), hand.darkened(0.15), 4, 3)
	a.joint("fruit", Vector3(0.062, 0.004, 0.118), "fore_r")
	m.ball(Vector3(0.062, -0.012, 0.120), Vector3(0.021, 0.021, 0.021), Color("d9874a"), 8, 6)
	a.sheet(2, 2, func(u: float, v: float) -> Vector3: return Vector3(0.062 + (u - 0.5) * 0.020 * sin(PI * clampf(v + 0.1, 0.0, 1.0)), -0.033 - v * 0.014, 0.120 + v * 0.014), Color("7b9446"))
	# Round haunches and grasping feet.
	for s: float in [-1.0, 1.0]:
		a.joint("leg_bl" if s < 0 else "leg_br", Vector3(s * 0.070, 0.125, -0.115), "all")
		m.ball(Vector3(s * 0.078, 0.095, -0.100), Vector3(0.052, 0.080, 0.080), limb, 10, 5)
		a.loft([Vector3(s * 0.088, 0.040, -0.120), Vector3(s * 0.090, 0.018, -0.080), Vector3(s * 0.092, 0.013, -0.028)], [Vector2(0.023, 0.024), Vector2(0.021, 0.016), Vector2(0.018, 0.011)],
				func(_u: float, v: float, _p: Vector3) -> Color: return limb.lerp(hand, smoothstep(0.3, 0.6, v)), 7, 4)
	# The tail lies round to one side.
	var tail := [Vector3(0, 0.125, -0.215), Vector3(0.022, 0.066, -0.325), Vector3(0.105, 0.050, -0.415), Vector3(0.225, 0.050, -0.425)]
	if ring:
		tail = [Vector3(0, 0.120, -0.215), Vector3(0.022, 0.040, -0.325), Vector3(0.110, 0.019, -0.415), Vector3(0.240, 0.013, -0.420)]
	a.bend("tail", tail, "body")
	var brush := 1.12 if k.id == "black" else (0.86 if k.id == "coppery" else 1.0)
	a.loft(tail, [0.026, 0.021, 0.017, 0.010] if ring else [0.032, 0.047 * brush, 0.050 * brush, 0.030 * brush], func(_u: float, v: float, _p: Vector3) -> Color:
		if ring:
			return Color(k.root).lerp(Color(k.tail), smoothstep(0.1, 0.4, v)).lerp(Color(k.tip), smoothstep(0.62, 0.68, v))
		return Color(k.root).lerp(Color(k.tail), smoothstep(0.18, 0.42, v)), 8, 11, Vector3.UP)  # Its end points sideways, so "side" has to be up.


## Straight out behind, for walking.
static func _trail(a: Animal, much := 1.0) -> void:
	a.tilt("tail_1", Vector3(0.10, 0.18, 0) * much)
	a.tilt("tail_2", Vector3(0, 0.55, 0) * much)
	a.tilt("tail_3", Vector3(0, 0.65, 0) * much)


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":
			a.usual(what, t)
			_trail(a)
			a.tilt("tail_1", Vector3(0, 0.10 * sin(a.way / ABOUT.stride * TAU), 0))
		"habit":  # Sits up and washes its face with both hands, over the nose and down again.
			a.breathe()
			var on_ := smoothstep(-0.55, -0.15, sin(t * 1.15 + 0.6))  # Stops between washes to look about.
			var rub := sin(t * 9.5)
			a.tilt("body", Vector3(-0.72, 0, 0))
			a.tilt("head", Vector3(0.50 + 0.30 * on_ - 0.07 * rub * on_, 0.10 * sin(t * 2.1) * on_, 0))
			if on_ < 0.5:
				a.glance("head", 0.5 * (1.0 - on_), 1.4)
			for s: float in [-1.0, 1.0]:
				var side := "l" if s < 0 else "r"
				a.tilt("leg_f" + side, Vector3(-0.42 - 0.55 * on_ + 0.13 * rub * on_, -s * 0.12 * on_, 0))
				a.tilt("fore_" + side, Vector3(-0.75 + 0.70 * on_ + 0.16 * rub * on_, -s * 0.10 * on_, 0))
			a.curl("tail", Vector3(0, -0.55, 0))
			a.tilt("tail_1", Vector3(0.80, 0, 0))
			a.slide("tail_1", Vector3(0, 0.062, 0))
		"gentle":  # Holds out one hand, waits, and has a piece of fruit from you.
			a.breathe()
			var k := Animal.during(t, 0.0, 3.7, 0.5)
			var out := Animal.during(t, 0.3, 2.35, 0.45)
			var eat := Animal.during(t, 1.95, 3.6, 0.45)
			a.tilt("body", Vector3(-0.52 * k, 0, 0))
			a.watch("head", 0.45 * k * (1.0 - eat))
			a.tilt("head", Vector3(0.30 * k + 0.44 * eat + 0.03 * eat * sin(t * 24.0), 0, 0.14 * out))
			a.tilt("leg_fr", Vector3(-1.02 * out - 1.02 * eat * (1.0 - out), -0.42 * eat, 0))
			a.tilt("fore_r", Vector3(0.22 * out + 0.10 * eat * (1.0 - out), -0.20 * eat, 0))
			a.tilt("leg_fl", Vector3(0.05 * k, 0, 0))
			a.tilt("fore_l", Vector3(-0.60 * k, 0, 0))
			a.tilt("tail_1", Vector3(0.57 * k, 0, 0))
			a.slide("tail_1", Vector3(0, 0.046 * k, 0))
			if t > 1.5 and t < 3.35:
				a.show_part("fruit", smoothstep(1.5, 1.65, t) * smoothstep(3.35, 2.9, t))
		"sleep":  # Curled down, nose to the ground, its tail round it.
			a.shut = true
			a.breathe("body", 0.03, 0.2)
			a.slide("body", Vector3(0, -0.018, 0))
			a.tilt("body", Vector3(0.10, 0, 0))
			a.tilt("head", Vector3(0.42, 0.45, 0.10))
			for leg: String in ["leg_fl", "leg_fr"]:
				a.tilt(leg, Vector3(-0.75, 0, 0))
			a.tilt("fore_l", Vector3(-0.60, 0, 0))
			a.tilt("fore_r", Vector3(-0.60, 0, 0))
			for ear: String in ["ear_l", "ear_r"]:
				a.tilt(ear, Vector3(-0.5, 0, 0))
			a.curl("tail", Vector3(0, -1.3, 0))
		_:
			a.usual(what, t)
			for ear: String in ["ear_l", "ear_r"]:  # Each turns by itself, listening.
				a.tilt(ear, Vector3(0, 0.45 * a.chance(floorf(a.clock * 0.9) + (0.5 if ear == "ear_l" else 0.0)), 0))
