extends RefCounted
## A wombat: a barrel on four short legs, with a big square head, small eyes, and claws for digging. The bare-nosed kind in three
## of its colours, and the southern hairy-nosed, which is silky grey, with a wide white muzzle and longer, pointed ears.

const KINDS := [
	{"id": "brown", "name": "Bare-nosed, brown", "back": "6c5c50", "belly": "8d7c6b", "face": "786759", "muzzle": "67574c", "nose": "2d272b", "ear": "57463a"},
	{"id": "sandy", "name": "Bare-nosed, sandy", "back": "b59f80", "belly": "d2c2a6", "face": "bfab8d", "muzzle": "a8927a", "nose": "5a4a48", "ear": "a08a6e"},
	{"id": "black", "name": "Bare-nosed, grey-black", "back": "45434a", "belly": "5c5a5f", "face": "4d4b51", "muzzle": "434147", "nose": "1f1c23", "ear": "36343b"},
	{"id": "hairy", "name": "Southern hairy-nosed", "back": "98958f", "belly": "d9d4c9", "face": "a5a19a", "muzzle": "f1ece0", "nose": "e2d5c6", "ear": "8d8881"},
]
const ABOUT := {"size": 0.62, "coat": "fur", "speed": 0.55, "stride": 0.34, "gait": "walk", "reach": 0.4,
	"face": {"yaw": 0.45, "top": -0.10}}


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var back := Color(k.back)
	var belly := Color(k.belly)
	var face := Color(k.face)
	var muzzle := Color(k.muzzle)
	var hairy: bool = k.id == "hairy"
	var m := a.kit
	# A barrel, a little higher behind, with next to no neck.
	a.joint("body", Vector3(0, 0.170, -0.110))
	a.joint("head", Vector3(0, 0.215, 0.105), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.075, 0.175, p.z))
	a.loft([Vector3(0, 0.160, -0.205), Vector3(0, 0.172, -0.130), Vector3(0, 0.170, -0.035), Vector3(0, 0.178, 0.060), Vector3(0, 0.200, 0.145)],
			[Vector2(0.122, 0.118), Vector3(0.156, 0.146, 0.128), Vector3(0.162, 0.148, 0.132), Vector3(0.148, 0.134, 0.124), Vector2(0.110, 0.100)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				return belly.lerp(back, smoothstep(-0.85, -0.15, up)).darkened(0.10 * smoothstep(0.4, 1.0, up)), 14, 12)
	# Head: broad, flat on top and square in front.
	a.on("head")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.215, 0.095), Vector3(0, 0.222, 0.172), Vector3(0, 0.206, 0.236), Vector3(0, 0.194, 0.276)],
			[Vector2(0.104, 0.094), Vector3(0.121, 0.094, 0.096), Vector3(0.103, 0.077, 0.080), Vector3(0.078, 0.060, 0.060)] if not hairy else
			[Vector2(0.104, 0.092), Vector3(0.121, 0.088, 0.096), Vector3(0.108, 0.070, 0.080), Vector3(0.088, 0.054, 0.062)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := belly.lerp(back.darkened(0.10 * smoothstep(0.4, 1.0, up)).lerp(face, smoothstep(0.25, 0.50, v)), smoothstep(-0.85, -0.20, up))
				if hairy:
					return c.lerp(muzzle, smoothstep(0.52, 0.72, v))
				return c.lerp(muzzle, smoothstep(0.60, 0.90, v)), 14, 10)
	# Nose: bare, broad and leathery, or furred over.
	a.loft([Vector3(0, 0.246, 0.290), Vector3(0, 0.226, 0.318), Vector3(0, 0.200, 0.327)], [Vector2(0.030, 0.012), Vector2(0.039, 0.016), Vector2(0.020, 0.011)], Color(k.nose), 10, 5)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.019, 0.214, 0.336), Vector3(0.0075, 0.006, 0.004), Color("201b20") if not hairy else Color("6b5650"), 5, 3)
	Face.mouth(a, Vector3(0, 0.167, 0.3260), [Vector3(0.022, 0.160, 0.321), Vector3(0.048, 0.163, 0.306), Vector3(0.072, 0.176, 0.281)], 0.0052, Color("3b2c2a"), Vector3(0.028, 0.017, 0.016))
	for s: float in [-1.0, 1.0]:
		var base := Vector3(s * 0.078, 0.290, 0.140)
		var out := Vector3(s * 0.42, 0.90, -0.05).normalized()
		var long := 0.080 if hairy else 0.054
		var wide := 0.026 if hairy else 0.030
		var across := out.cross(Vector3.BACK).normalized()
		a.joint("ear_l" if s < 0 else "ear_r", base, "head")
		a.loft([base - out * 0.012, base + out * long * 0.50, base + out * long], [Vector2(wide, 0.016), Vector2(wide, 0.012), Vector2(0.007 if hairy else 0.016, 0.007)], Color(k.ear), 8, 4, across)
		a.sheet(4, 3, func(u: float, v: float) -> Vector3:
			var x := u * 2.0 - 1.0
			return base + out * long * lerpf(0.05, 0.92, v) + across * x * wide * 0.68 * sin(PI * lerpf(0.30, 0.90, v)) + Vector3(0, 0, 0.0155 - 0.006 * x * x - 0.005 * v), Color("c9a898").lerp(WHITE, 0.5 if hairy else 0.0))
	m.glow = 0.0
	a.on("head")
	Face.eyes(a, Vector3(0.071, 0.256, 0.221), 0.0290, {"lid": face.darkened(0.10), "iris": Color("5f3d2a"), "yaw": ABOUT.face.yaw})
	# Four short pillars, toes a little in, with long pale claws.
	for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		var s := -1.0 if leg.ends_with("l") else 1.0
		var front := leg[4] == "f"
		var z := 0.072 if front else -0.140
		var x := 0.088 if front else 0.092
		a.joint(leg, Vector3(s * x, 0.125, z), "body")
		a.loft([Vector3(s * (x - 0.022), 0.135, z - 0.005), Vector3(s * (x + 0.006), 0.070, z), Vector3(s * (x + 0.010), 0.026, z + 0.018)], [Vector2(0.050, 0.060) if front else Vector2(0.056, 0.076), Vector2(0.053, 0.056), Vector2(0.047, 0.052)],
				func(_u: float, v: float, _p: Vector3) -> Color: return back.darkened(0.22 * smoothstep(0.45, 0.9, v)), 8, 5, Vector3.RIGHT, 0.5)
		for i in 3:
			var cx := s * (x + 0.010) + (i - 1) * 0.024
			m.tube([Vector3(cx, 0.024, z + 0.040), Vector3(cx, 0.016, z + 0.074), Vector3(cx, 0.006, z + 0.090)], [0.012, 0.009, 0.002], Color("cdbda4") if k.id != "black" else Color("8f867c"), 4, 1)


const WHITE := Color("f4efe4")


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":  # A rolling waddle, the hips a beat behind the shoulders.
			a.usual(what, t)
			var k := a.way / ABOUT.stride * TAU
			a.tilt("body", Vector3(0, 0.05 * sin(k - 0.6), 0.075 * sin(k)))
			a.tilt("head", Vector3(0.10, 0, -0.06 * sin(k)))
			a.slide("body", Vector3(0.006 * sin(k), 0.004 * absf(sin(k)), 0))
		"habit":  # Sits, and scratches its flank slowly with a hind foot, looking at nothing.
			a.breathe()
			var k := Animal.during(fposmod(t, 6.0), 0.5, 4.6, 0.6)
			var rub := sin(t * 9.0) * smoothstep(0.9, 1.3, fposmod(t, 6.0))
			_sit(a, 1.0)
			a.tilt("body", Vector3(0, 0, 0.16 * k + 0.018 * rub * k))
			a.tilt("leg_br", Vector3((-0.95 + 0.24 * rub) * k, 0, 0.55 * k))
			a.tilt("head", Vector3(-0.12 * k, -0.35 * k, 0.16 * k))
			a.glance("head", 0.3 * (1.0 - k), 2.8)
		"gentle":  # Sits, leans, and goes over on its side.
			var sit := Animal.during(t, 0.0, 3.7, 0.7)
			var over := Animal.during(t, 0.9, 3.0, 0.7)
			a.breathe("body", 0.03, 0.3)
			_sit(a, sit * (1.0 - over))
			a.tilt("all", Vector3(0, 0, -1.45 * over))
			a.slide("all", Vector3(0.10, 0.145, 0) * over)
			for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
				a.tilt(leg, Vector3((-0.35 if leg[4] == "f" else 0.25) * over + 0.08 * over * sin(t * 5.0 + leg.unicode_at(5)), 0, 0))
			a.tilt("head", Vector3(-0.10, 0, 0.30) * over)
		"sleep":  # Flat out on its belly with its legs tucked away.
			a.shut = true
			a.breathe("body", 0.03, 0.2)
			a.slide("body", Vector3(0, -0.036, 0))
			for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
				a.slide(leg, Vector3(0, 0.034, 0))
				a.swell(leg, Vector3(1.0, 0.9, 1.0))
			a.tilt("head", Vector3(0.20, 0, 0.08))
		_:
			a.usual(what, t)
			for i in 2:
				var beat := floorf(a.clock * (0.5 + 0.2 * i))
				a.tilt("ear_l" if i == 0 else "ear_r", Vector3(0, 0.3 * a.chance(beat + i * 30.0), 0))


## Down on its haunches, front legs straight.
static func _sit(a: Animal, k: float) -> void:
	a.slide("body", Vector3(0, -0.030 * k, 0))
	a.tilt("body", Vector3(-0.42 * k, 0, 0))
	a.tilt("head", Vector3(0.30 * k, 0, 0))
	for leg: String in ["leg_fl", "leg_fr"]:
		a.tilt(leg, Vector3(0.36 * k, 0, 0))
		a.slide(leg, Vector3(0, -0.028 * k, 0))
	for leg: String in ["leg_bl", "leg_br"]:
		a.tilt(leg, Vector3(-0.60 * k, 0, 0))
		a.slide(leg, Vector3(0, 0.030 * k, 0.01 * k))
