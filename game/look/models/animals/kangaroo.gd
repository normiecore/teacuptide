extends RefCounted
## A kangaroo: narrow shoulders over heavy haunches, long feet, and a tail thick enough to sit on. The greys, both sexes of the
## red, and a small ring-tailed cousin from the rocks, the yellow-footed rock wallaby, which is half the size. A red female is a good deal smaller than a
## male, as they are.

const KINDS := [
	{"id": "eastern", "name": "Eastern grey", "back": "8d8478", "belly": "f0e8da", "limb": "a69c8f", "face": "b0a698", "muzzle": "938879", "paw": "3a3231", "tail": "4a413d", "ear": "7a6d61", "eye": 0.7, "long": 0.92, "big": 1.0, "chest": 1.0},
	{"id": "western", "name": "Western grey", "back": "655548", "belly": "cfc0aa", "limb": "66544a", "face": "4f3d34", "muzzle": "3f312c", "paw": "2b2425", "tail": "2f2727", "ear": "3b302d", "eye": 0.0, "long": 1.04, "big": 0.96, "chest": 1.0},
	{"id": "red", "name": "Red, male", "back": "9a6a50", "belly": "efe0cb", "limb": "c4a690", "face": "a57c65", "muzzle": "b3a192", "paw": "46332e", "tail": "cdb29c", "ear": "957364", "eye": 0.0, "long": 1.10, "big": 1.05, "chest": 1.20},
	{"id": "flyer", "name": "Red, blue-grey female", "back": "8e9396", "belly": "f4efe4", "limb": "d6d3cc", "face": "a2a5a6", "muzzle": "c4c2bd", "paw": "4c4648", "tail": "dbd8d0", "ear": "888c8f", "eye": 0.0, "long": 1.14, "big": 0.80, "chest": 0.90},
	{"id": "rock", "name": "Yellow-footed rock wallaby", "back": "9a8c7d", "belly": "f1e8d8", "limb": "bd9060", "face": "a18f7c", "muzzle": "94806c", "paw": "806250", "tail": "c0a078", "ear": "bd9468", "eye": 0.0, "long": 0.92, "big": 0.54, "chest": 0.95},
]
const ABOUT := {"size": 1.35, "coat": "fur", "speed": 2.6, "stride": 1.5, "gait": "hop", "leap": 0.28, "reach": 0.8}
const WHITE := Color("f4efe4")
const BLACK := Color("2c2527")
const HIP := Vector3(0, 0.46, -0.10)


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var back := Color(k.back)
	var belly := Color(k.belly)
	var limb := Color(k.limb)
	var face := Color(k.face)
	var muzzle := Color(k.muzzle)
	var paw := Color(k.paw)
	var red: bool = k.id in ["red", "flyer"]
	var rock: bool = k.id == "rock"
	var w: float = k.chest
	var m := a.kit
	# Trunk and neck in one piece: a long pear.
	a.joint("body", HIP)
	a.joint("head", Vector3(0, 1.030, 0.140), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.99, 1.10, p.y))
	a.loft([Vector3(0, 0.375, -0.200), Vector3(0, 0.480, -0.115), Vector3(0, 0.640, -0.010), Vector3(0, 0.800, 0.070), Vector3(0, 0.930, 0.115), Vector3(0, 1.040, 0.140), Vector3(0, 1.130, 0.150)],
			[Vector2(0.105, 0.105), Vector2(0.165, 0.172), Vector2(0.156, 0.168), Vector2(0.116 * w, 0.122), Vector2(0.094 * w, 0.096), Vector2(0.060 * w, 0.066), Vector2(0.050, 0.055)],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := belly.lerp(back, smoothstep(-0.72, -0.15, up))
				if rock:
					c = c.lerp(BLACK, 0.75 * smoothstep(0.90, 0.98, up) * smoothstep(0.62, 0.74, p.y))
				return c.darkened(0.10 * smoothstep(0.3, 1.0, up)), 14 if rock else 13, 12)
	if rock:  # A white line down each flank.
		a.on("body")
		for s: float in [-1.0, 1.0]:
			a.loft([Vector3(s * 0.113, 0.800, 0.052), Vector3(s * 0.151, 0.660, -0.018), Vector3(s * 0.165, 0.540, -0.095)], [Vector2(0.006, 0.010), Vector2(0.009, 0.016), Vector2(0.006, 0.012)], WHITE, 4, 3)
	# Head: long and fine, like a deer's, with a blunt soft nose.
	a.on("head")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 1.130, 0.105), Vector3(0, 1.152, 0.190), Vector3(0, 1.128, 0.268), Vector3(0, 1.108, 0.326)],
			[Vector2(0.060, 0.064), Vector3(0.077, 0.072, 0.074), Vector3(0.060, 0.052, 0.064), Vector3(0.051, 0.043, 0.050)],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := belly.lerp(face, smoothstep(-0.80, -0.30, up))
				c = c.lerp(muzzle, smoothstep(0.55, 0.85, v) * smoothstep(-0.8, -0.2, up))
				c = c.lerp(back.darkened(0.45), float(k.eye) * smoothstep(0.052, 0.020, Vector2(p.y - 1.168, p.z - 0.225).length()))
				if rock:
					c = c.lerp(BLACK, 0.7 * smoothstep(0.86, 0.97, up) * smoothstep(0.65, 0.45, v))
				return c, 13, 11)
	if red or rock:  # A white stripe from the mouth back along the cheek, with black whisker marks before it on a red.
		for s: float in [-1.0, 1.0]:
			a.loft([Vector3(s * 0.053, 1.101, 0.310), Vector3(s * 0.062, 1.111, 0.260), Vector3(s * 0.074, 1.128, 0.190)], [Vector2(0.005, 0.010), Vector2(0.007, 0.013), Vector2(0.006, 0.010)], WHITE, 5, 4)
			if red:
				m.ball(Vector3(s * 0.047, 1.119, 0.322), Vector3(0.008, 0.012, 0.020), Color("4a4242"), 6, 4)
	m.ball(Vector3(0, 1.130, 0.354), Vector3(0.029, 0.019, 0.017), BLACK if not red else Color("5a4a48"), 7, 4)
	a.loft([Vector3(-0.053, 1.089, 0.290), Vector3(-0.038, 1.084, 0.342), Vector3(0, 1.083, 0.361), Vector3(0.038, 1.084, 0.342), Vector3(0.053, 1.089, 0.290)], [0.003, 0.0035, 0.004, 0.0035, 0.003], muzzle.darkened(0.45), 3, 5, Vector3.UP)
	# Ears that turn one at a time.
	for s: float in [-1.0, 1.0]:
		var long: float = 0.155 * float(k.long)
		var base := Vector3(s * 0.040, 1.190, 0.125)
		var out := Vector3(s * 0.36, 0.93, -0.06).normalized()
		a.joint("ear_l" if s < 0 else "ear_r", base, "head")
		var wide := 0.038 if red else 0.042
		m.glow = Figure.FACE
		a.loft([base, base + out * long * 0.45, base + out * long * 0.80, base + out * long], [Vector2(0.021, 0.018), Vector2(wide, 0.014), Vector2(wide * 0.74, 0.010), Vector2(0.010 if red else 0.017, 0.006)],
				func(_u: float, v: float, _p: Vector3) -> Color: return Color(k.ear).lerp(BLACK, 0.35 * smoothstep(0.75, 1.0, v)), 7, 4, Vector3(1, -s * 0.36, 0).normalized())
		var across := Vector3(1, -s * 0.36, 0).normalized()
		a.sheet(4, 4, func(u: float, v: float) -> Vector3:
			var x := u * 2.0 - 1.0
			return base + out * long * lerpf(0.10, 0.90, v) + across * x * wide * 0.72 * sin(PI * lerpf(0.16, 0.90, v)) + Vector3(0, 0, 0.0165 - 0.006 * x * x - 0.006 * absf(v - 0.4)),
				Color("d9bfae").lerp(WHITE, 0.6 if k.id == "western" or red else 0.15))
	m.glow = 0.0
	a.on("head")
	a.eyes(Vector3(0.063, 1.170, 0.218), 0.0235, null, Vector3(0.82, 0.16, 0.50))
	# Short arms with dark hands.
	for s: float in [-1.0, 1.0]:
		a.joint("arm_l" if s < 0 else "arm_r", Vector3(s * 0.085 * w, 0.905, 0.130), "body")
		a.loft([Vector3(s * 0.082 * w, 0.915, 0.120), Vector3(s * 0.122 * w, 0.785, 0.125), Vector3(s * 0.096 * w, 0.690, 0.215), Vector3(s * 0.080, 0.625, 0.262)],
				[Vector2(0.044 * w, 0.056), Vector2(0.036 * w, 0.040), Vector2(0.025, 0.026), Vector2(0.024, 0.018)],
				func(_u: float, v: float, _p: Vector3) -> Color: return back.lerp(limb, smoothstep(0.15, 0.4, v)).lerp(paw, smoothstep(0.66, 0.84, v)), 7, 7)
	# Haunch, shin and the long foot.
	for s: float in [-1.0, 1.0]:
		var leg := "leg_l" if s < 0 else "leg_r"
		a.joint(leg, Vector3(s * 0.12, HIP.y, HIP.z), "all")
		a.loft([Vector3(s * 0.112, 0.475, -0.150), Vector3(s * 0.138, 0.410, -0.040), Vector3(s * 0.152, 0.320, 0.055), Vector3(s * 0.150, 0.180, -0.030), Vector3(s * 0.145, 0.060, -0.135)],
				[Vector2(0.080, 0.125), Vector2(0.092, 0.165), Vector2(0.064, 0.092), Vector2(0.036, 0.046), Vector2(0.029, 0.034)],
				func(_u: float, v: float, _p: Vector3) -> Color: return back.lerp(limb, smoothstep(0.15, 0.62, v)), 8, 10)
		a.joint("foot_" + leg.right(1), Vector3(s * 0.145, 0.045, -0.140), leg)
		a.loft([Vector3(s * 0.145, 0.040, -0.150), Vector3(s * 0.150, 0.034, 0.000), Vector3(s * 0.156, 0.026, 0.130), Vector3(s * 0.158, 0.018, 0.215)], [Vector2(0.028, 0.034), Vector2(0.030, 0.028), Vector2(0.032, 0.022), Vector2(0.015, 0.014)],
				func(_u: float, v: float, _p: Vector3) -> Color: return limb.lerp(paw, smoothstep(0.52, 0.85, v)), 6, 5)
	# The tail, which takes its share of the weight.
	var thin := 0.72 if rock else 1.0
	var tail := [Vector3(0, 0.430, -0.165), Vector3(0, 0.215, -0.390), Vector3(0, 0.068, -0.620), Vector3(0, 0.034, -0.980 if not rock else -1.120)]
	a.bend("tail", tail, "body")
	a.loft(tail, [0.098 * thin, 0.070 * thin, 0.046 * thin, 0.022 if not rock else 0.032],
			func(u: float, v: float, _p: Vector3) -> Color:
				if rock:
					return Color(k.tail).lerp(Color("4a342a"), 0.9 * smoothstep(0.0, 0.5, sin(v * TAU * 6.0 - 1.0)) * smoothstep(0.16, 0.28, v)).lerp(back, smoothstep(0.22, 0.05, v))
				return back.lerp(Color(k.tail), smoothstep(0.35, 0.9, v)).lerp(belly, 0.5 * smoothstep(-0.4, -0.9, Figure.up_of(u))), 7 if rock else 8, 14 if rock else 10)


## Down on its forepaws, as it grazes.
static func _down(a: Animal, k: float) -> void:
	a.slide("body", Vector3(0, -0.055 * k, 0.02 * k))
	a.tilt("body", Vector3(1.16 * k, 0, 0))
	for arm: String in ["arm_l", "arm_r"]:
		a.tilt(arm, Vector3(-0.78 * k, 0, 0))
	a.tilt("tail_1", Vector3(-1.10 * k, 0, 0))


## How high the hips are carried so that the lowest end of the foot is just on the ground.
static func _stand(leg: float, foot: float) -> float:
	var heel := HIP.y - 0.415 * cos(leg) + 0.040 * sin(leg)
	return -minf(heel - 0.045, heel - 0.355 * sin(leg + foot) - 0.027)


static func _ears(a: Animal, much := 1.0) -> void:
	for i in 2:
		var beat := a.clock / (1.3 + 0.5 * i)
		var n := floorf(beat)
		var to := lerpf(a.chance(n + i * 40.0), a.chance(n + 1.0 + i * 40.0), smoothstep(0.0, 0.16, beat - n))
		a.tilt("ear_l" if i == 0 else "ear_r", Vector3(0, 0.75 * to * much, 0))


static func act(a: Animal, what: String, t: float) -> void:
	var big: float = KINDS[a.kind].big
	a.swell("all", Vector3.ONE * big)
	match what:
		"go", "run":  # The bound: down and off again in a third of the time, then a long quiet float.
			var k := fposmod(a.way / (ABOUT.stride * big), 1.0)
			var ground := 0.32
			var leg := 0.0
			var foot := 0.0
			var air := clampf((k - ground) / (1.0 - ground), 0.0, 1.0)
			if k < ground:
				var g := k / ground
				leg = lerpf(-0.50, 0.62, g)
				foot = -leg + 0.85 * smoothstep(0.55, 1.0, g)
			else:
				var back := smoothstep(0.15, 0.85, air)
				leg = lerpf(0.62, -0.50, back)
				foot = lerpf(0.23, 0.50, back)
			var up := lerpf(_stand(-0.50, 0.50), _stand(0.62, 0.23), 1.0 - air) + ABOUT.leap * Animal.arc(air) if k >= ground else _stand(leg, foot)
			a.slide("all", Vector3(0, up * big, 0))
			var pitch := sin((k - 0.16) * TAU)
			a.tilt("body", Vector3(0.62 + 0.10 * pitch, 0, 0))
			a.tilt("head", Vector3(-0.46 - 0.10 * pitch, 0, 0))
			for side: String in ["l", "r"]:
				a.tilt("leg_" + side, Vector3(leg, 0, 0))
				a.tilt("foot_" + side, Vector3(foot, 0, 0))
				a.tilt("arm_" + side, Vector3(-0.35 - 0.12 * pitch, 0, 0))
				a.tilt("ear_" + side, Vector3(-0.25, 0, 0))
			a.tilt("tail_1", Vector3(-0.17 + 0.20 * pitch, 0, 0))
			a.tilt("tail_2", Vector3(-0.10 + 0.20 * sin((k - 0.28) * TAU), 0, 0))
			a.tilt("tail_3", Vector3(-0.08 + 0.18 * sin((k - 0.40) * TAU), 0, 0))
		"habit":  # Lies on one side, propped on an elbow, and scratches its chest.
			a.breathe("body", 0.02, 0.25)
			a.slide("all", Vector3(0.20, 0.10, 0) * big)
			a.tilt("all", Vector3(0, 0, -1.36))
			a.tilt("body", Vector3(0.10, 0, 0.50))
			a.tilt("head", Vector3(0.05, 0, 0.65))
			a.glance("head", 0.35, 3.0, 0.06)
			_ears(a)
			a.tilt("arm_r", Vector3(-0.15, 0, 0.75))
			var busy := Animal.during(fposmod(t, 5.0), 0.8, 3.6, 0.4)
			a.tilt("arm_l", Vector3((-0.55 + 0.16 * sin(t * 17.0)) * busy, 0, 0.42 * busy))
			a.tilt("leg_l", Vector3(-0.22, 0, 0.30))
			a.tilt("foot_l", Vector3(0.10, 0, 0))
			a.tilt("tail_1", Vector3(-0.35, 0, -0.45))
		"gentle":  # Comes down on its forepaws and sniffs towards you.
			var k := Animal.during(t, 0.0, 3.6, 0.8)
			a.breathe()
			_down(a, k * 0.92)
			a.tilt("head", Vector3((-0.92 + 0.045 * sin(t * 19.0) * smoothstep(1.0, 1.4, t)) * k, 0, 0))
			a.watch("head", 0.0)
			_ears(a, 1.0 - k)
		"sleep":  # Down in a crouch, chin low and ears back.
			a.shut = true
			a.breathe("body", 0.025, 0.2)
			a.slide("all", Vector3.ZERO)
			_down(a, 1.0)
			a.tilt("head", Vector3(-0.42, 0, 0.10))
			for ear: String in ["ear_l", "ear_r"]:
				a.tilt(ear, Vector3(-0.55, 0, 0))
		_:
			a.usual(what, t)
			_ears(a, 0.3 if what == "wary" else 1.0)
