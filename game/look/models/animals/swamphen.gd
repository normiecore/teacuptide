extends RefCounted
## A purple swamphen: a hen-sized bird on long red legs, with toes longer than its shins and one solid red wedge of a face. Only
## the front of it is blue. The back is black, and the white is all under the tail, where a flick shows it. The moorhen of the
## same ponds is smaller and shorter in the leg, with a yellow tip to its bill.

const KINDS := [
	{"id": "eastern", "name": "Eastern", "front": "43457a", "face": "2c2b3e", "crown": "24202a", "back": "26242b", "wing": "26242b", "blue": "43457a", "belly": "25232c", "bill": "aa4a3f", "tip": "b36455", "shield": "aa4a3f", "legs": "ab6957", "joint": "6a5a58", "eye": "93382a"},
	{"id": "western", "name": "South-western", "front": "57809c", "face": "57809c", "crown": "2c2526", "back": "44372f", "wing": "3f342e", "blue": "57809c", "belly": "4d4869", "bill": "aa4a3f", "tip": "b36455", "shield": "aa4a3f", "legs": "a46e63", "joint": "66695e", "eye": "93382a"},
	{"id": "young", "name": "Young", "front": "545c74", "face": "3b3638", "crown": "38322f", "back": "3d352f", "wing": "393230", "blue": "545c74", "belly": "bdb8b0", "bill": "5d5250", "tip": "4a4342", "shield": "6b5450", "legs": "b48d7e", "joint": "8a736a", "eye": "4a3226"},
	{"id": "moorhen", "name": "Dusky moorhen", "front": "4a4d53", "face": "2d2f34", "crown": "2b2c31", "back": "574e40", "wing": "473f35", "blue": "4b443a", "belly": "54575d", "bill": "ad4e40", "tip": "d3ba5e", "shield": "b5603f", "legs": "b27453", "joint": "75775f", "eye": "7a4030"},
	{"id": "flecked", "name": "White-flecked", "front": "43457a", "face": "2c2b3e", "crown": "24202a", "back": "26242b", "wing": "26242b", "blue": "43457a", "belly": "25232c", "bill": "aa4a3f", "tip": "b36455", "shield": "aa4a3f", "legs": "ab6957", "joint": "6a5a58", "eye": "93382a"},
]
const ABOUT := {"size": 0.46, "coat": "feather", "speed": 0.42, "gait": "strut", "stride": 0.25, "bob": 0.030, "flap": {"rate": 5.0, "high": 0.55, "low": 0.42, "glide": 0.10}, "perch": true, "hidden": ["reed"], "reach": 0.5}
const LIFT := -1.22  ## How far the thigh comes up to bring a foot to the bill, and the shin after it.
const FOLD := -0.98


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var front := Color(k.front)
	var face := Color(k.face)
	var crown := Color(k.crown)
	var back := Color(k.back)
	var wing := Color(k.wing)
	var blue := Color(k.blue)
	var belly := Color(k.belly)
	var bill := Color(k.bill)
	var tip := Color(k.tip)
	var shield := Color(k.shield)
	var legs := Color(k.legs)
	var knee := Color(k.joint)
	var white := Color("f4efe4")
	var moor: bool = k.id == "moorhen"
	var young: bool = k.id == "young"
	var west: bool = k.id == "western"
	var flecked: bool = k.id == "flecked"
	var y := -0.040 if moor else 0.0  # Shorter legs.
	var m := a.kit
	var clean := -2.51  # Without the clay specks.
	m.glow = clean
	var fleck := func(p: Vector3) -> float:  # Whole white feathers here and there, as some old birds have.
		if not flecked:
			return 0.0
		return smoothstep(0.55, 1.05, sin(p.x * 95.0 + sin(p.y * 60.0) * 2.0) + sin(p.y * 88.0 + p.z * 50.0) + sin(p.z * 104.0 - p.x * 42.0))
	# Body and neck in one: a deep oval, deeper than it is wide, with a nearly flat back.
	var neck := [Vector3(0, y + 0.312, 0.082), Vector3(0, y + 0.360, 0.091), Vector3(0, y + 0.405, 0.092)]
	a.joint("body", Vector3(0, y + 0.215, -0.015))
	a.joint("neck_1", neck[0], "body")
	a.joint("neck_2", neck[1], "neck_1")
	var one: int = a.names["body"]
	a._from_here(Figure._along.bind([Vector3(0, y + 0.210, -0.115), Vector3(0, y + 0.260, 0.050)] + neck, PackedInt32Array([one, one, one, a.names["neck_1"], a.names["neck_2"]])))
	a.loft([Vector3(0, y + 0.213, -0.122), Vector3(0, y + 0.216, -0.062), Vector3(0, y + 0.236, 0.012), Vector3(0, y + 0.274, 0.062)] + neck,
			[Vector2(0.026, 0.022), Vector3(0.056, 0.050, 0.054), Vector3(0.064, 0.056, 0.070), Vector3(0.050, 0.046, 0.056), 0.0345, 0.0265, 0.0240],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var h := p.y - y
				# Black back, below a blue collar.
				var c := front.lerp(back, smoothstep(0.050, 0.032, p.z - 0.05 * smoothstep(0.9, 0.3, up)) * smoothstep(-0.05, 0.20, up))
				c = c.lerp(belly, smoothstep(-0.05, -0.55, up) * smoothstep(0.030 if not west else 0.085, -0.010 if not west else 0.030, p.z))
				if young:  # Pale tips to the feathers of the breast.
					c = c.lerp(Color("d8d2c6"), 0.45 * smoothstep(0.3, 0.9, sin(p.y * 330.0 + sin(u * TAU * 6.0) * 1.6)) * smoothstep(0.1, -0.3, up) * smoothstep(0.34, 0.28, h))
				c = c.lerp(crown, smoothstep(0.35, 0.8, up) * smoothstep(0.330, 0.372, h))
				c = c.lerp(face, smoothstep(0.375, 0.405, h) * (1.0 - smoothstep(0.35, 0.8, up)))
				return c.lerp(white, maxf(0.9 * fleck.call(p), 0.0 if moor else smoothstep(0.05, -0.25, up) * smoothstep(-0.085, -0.100, p.z))), 12, 16)
	# Head: small, with the bill and the shield on its brow one red slab.
	a.joint("head", Vector3(0, y + 0.408, 0.092), "neck_2")
	m.glow = Figure.FACE
	a.loft([Vector3(0, y + 0.415, 0.071), Vector3(0, y + 0.423, 0.098), Vector3(0, y + 0.416, 0.130)], [Vector2(0.0235, 0.0235), Vector3(0.0285, 0.0270, 0.0265), Vector3(0.0165, 0.0170, 0.0165)],
			func(u: float, _v: float, p: Vector3) -> Color: return face.lerp(crown, smoothstep(0.0, 0.5, Figure.up_of(u))).lerp(white, 0.9 * fleck.call(p * 1.5)), 12, 5)
	var big := 0.80 if moor or young else 1.0
	a.loft([Vector3(0, y + 0.421, 0.116), Vector3(0, y + 0.417, 0.145), Vector3(0, y + 0.408, 0.165), Vector3(0, y + 0.398, 0.179)],
			[Vector3(0.0155, 0.0190 * big, 0.0080), Vector3(0.0110, 0.0130 * big, 0.0060), Vector3(0.0070, 0.0085 * big, 0.0040), Vector3(0.0020, 0.0028, 0.0020)],
			func(_u: float, _v: float, p: Vector3) -> Color: return bill.lerp(tip, smoothstep(0.158, 0.164, p.z) if moor else smoothstep(0.155, 0.180, p.z)), 8, 6)
	a.joint("jaw", Vector3(0, y + 0.411, 0.112), "head")
	a.loft([Vector3(0, y + 0.411, 0.116), Vector3(0, y + 0.407, 0.142), Vector3(0, y + 0.398, 0.173)], [Vector3(0.0140, 0.004, 0.0095 * big), Vector3(0.0098, 0.003, 0.0070 * big), Vector3(0.0025, 0.001, 0.0020)],
			func(_u: float, _v: float, p: Vector3) -> Color: return bill.darkened(0.08).lerp(tip, smoothstep(0.152, 0.158, p.z) if moor else 0.0), 6, 4)
	a.on("head")
	var end := 0.088 if not west else 0.099  # In the west the shield stops square above the eye.
	if young or moor:
		end = 0.104
	a.loft([Vector3(0, y + (0.4500 if end < 0.1 else 0.4470), end), Vector3(0, y + 0.4470, 0.112), Vector3(0, y + 0.4340, 0.131)],
			[Vector2(0.0135 if west else 0.0105, 0.0045), Vector2(0.0150 * (0.85 if young or moor else 1.0), 0.0060), Vector2(0.0125, 0.0070)], shield, 7, 4)
	a.eyes(Vector3(0.0208, y + 0.4270, 0.1105), 0.0086, Color(k.eye), Vector3(0.90, 0.05, 0.42), 0.68)
	m.glow = clean
	# Folded wings, plain black, with blue along the front edge.
	a.joint("folded", Vector3(0, y + 0.26, 0.02), "body")
	for s: float in [-1.0, 1.0]:
		a.loft([Vector3(0.042 * s, y + 0.281, 0.056), Vector3(0.0585 * s, y + 0.251, 0.004), Vector3(0.0450 * s, y + 0.233, -0.070), Vector3(0.017 * s, y + 0.229, -0.122)],
				[Vector2(0.012, 0.022), Vector2(0.0145, 0.042), Vector2(0.014, 0.031), Vector2(0.004, 0.007)],
				func(u: float, v: float, p: Vector3) -> Color:
					var low := 1.0 - absf(u - 0.5) * 2.0
					var c := wing.lightened(0.05 * smoothstep(0.2, 0.9, sin(low * 9.0 + v * 26.0)))
					c = c.lerp(blue, maxf(smoothstep(0.17, 0.10, v), 0.85 * smoothstep(0.72, 0.88, low) * smoothstep(0.75, 0.55, v)) * (0.7 if young else 1.0))
					if moor:  # A thin pale line along the flank, on some.
						c = c.lerp(white, 0.35 * smoothstep(0.86, 0.96, low) * smoothstep(0.7, 0.5, v))
					return c.lerp(white, 0.95 * fleck.call(p)), 8, 8)
	# Broad round wings on one joint each: it flies with quick shallow beats.
	for s: float in [-1.0, 1.0]:
		var at := Vector3(0.040 * s, y + 0.272, 0.034)
		a.joint("wing_l" if s < 0.0 else "wing_r", at, "body")
		a.sheet(9, 3, func(u: float, v: float) -> Vector3:
			var w := sin(u * PI * 0.5)  # Closer rows at the end, for a round tip.
			var wide := 0.150 * lerpf(1.0, 0.80, w) * sqrt(maxf(1.0 - pow(w, 5.0), 0.002))
			return at + Vector3(s * w * 0.330, 0.018 * sin(w * PI) - 0.012 * v * v - 0.020 * w * w, 0.055 + 0.022 * sin(w * PI) - 0.040 * w * w - v * wide), func(u: float, v: float, p: Vector3) -> Color:
			return wing.lerp(blue, smoothstep(0.42, 0.18, v) * (0.8 if not moor else 0.3)).lightened(0.05 * smoothstep(0.3, 0.9, sin(u * 40.0)) * smoothstep(0.4, 0.6, v)).lerp(white, 0.95 * fleck.call(p)))
	# Legs: feathered to above the ankle, then red, with smoky joints and toes longer than the shin.
	var ankle := 0.094 + y * 0.72
	var toe := 0.098 if not moor else 0.076
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var hip := Vector3(0.032 * s, y + 0.215, -0.018)
		var bend := Vector3(0.036 * s, ankle, -0.044)
		var foot := Vector3(0.038 * s, 0.0075, -0.012)
		a.joint("leg_" + side, hip, "all")
		m.tube([hip, hip.lerp(bend, 0.6), bend], [0.012, 0.0085, 0.0080], func(_u: float, v: float, _p: Vector3) -> Color: return legs.lerp(knee, 0.75 * smoothstep(0.90, 1.0, v)), 5, 3)
		a.loft([hip + Vector3(0, 0.010, 0), hip.lerp(bend, 0.35), hip.lerp(bend, 0.68)], [Vector2(0.022, 0.034), Vector2(0.021, 0.027), Vector2(0.0100, 0.0110)], belly if not young else belly.lerp(front, 0.5), 6, 2)
		a.joint("shin_leg_" + side, bend, "leg_" + side)
		m.tube([bend, bend.lerp(foot, 0.5), foot], [0.0088, 0.0068, 0.0072], func(_u: float, v: float, _p: Vector3) -> Color: return legs.lerp(knee, 0.75 * smoothstep(0.16, 0.0, v)), 6, 3)
		for j in 3:
			var turned: Vector3 = Vector3([-0.44, 0.03, 0.50][j] * s, 0, 1.0).normalized() * toe * [0.78, 1.0, 0.85][j]
			m.tube([foot, foot + turned * 0.5 + Vector3(0, 0.001, 0), foot + turned + Vector3(0, -0.0040, 0)], [0.0068, 0.0054, 0.0026], func(_u: float, v: float, _p: Vector3) -> Color:
				return legs.lerp(knee, 0.7 * smoothstep(0.16, 0.04, absf(v - 0.5))).lerp(knee, smoothstep(0.88, 1.0, v)), 4, 4)
		m.tube([foot, foot + Vector3(-0.008 * s, -0.0040, -toe * 0.5)], [0.0062, 0.0026], legs, 4, 1)
	# A reed held in the right foot. It is drawn so that it stands up when the foot is at the bill.
	a.joint("reed", Vector3(0.038, 0.0075, 0.010), "shin_leg_r")
	var stands := Basis(Vector3.RIGHT, -(LIFT + FOLD))
	var hold := Vector3(0.036, 0.0, 0.016)
	m.tube([hold + stands * Vector3(0.010, -0.085, 0.020), hold, hold + stands * Vector3(-0.026, 0.106, 0.024)], [0.0032, 0.0052, 0.0062],
			func(_u: float, v: float, _p: Vector3) -> Color: return Color("76894a").lerp(Color("e4dfbe"), smoothstep(0.45, 0.85, v)), 5, 4)
	# Short tail, black on top and pure white under it. A moorhen has only a white stripe down each side.
	a.joint("tail", Vector3(0, y + 0.214, -0.108), "body")
	a.loft([Vector3(0, y + 0.212, -0.100), Vector3(0, y + 0.211, -0.140), Vector3(0, y + 0.218, -0.196)], [Vector3(0.024, 0.024, 0.018), Vector3(0.030, 0.021, 0.010), Vector3(0.022, 0.003, 0.003)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := -Figure.up_of(u)  # The path runs backwards.
				var under := smoothstep(0.05, -0.15, up)
				if moor:
					under *= smoothstep(-0.92, -0.70, up)
				return back.lerp(white, maxf(under, 0.95 * fleck.call(p))), 9, 5)


## Bends the neck and the head.
static func bow(a: Animal, one: float, two: float, head: float, k := 1.0) -> void:
	a.tilt("neck_1", Vector3(one * k, 0, 0))
	a.tilt("neck_2", Vector3(two * k, 0, 0))
	a.tilt("head", Vector3(head * k, 0, 0))


## A quick jerk of the tail now and then, which shows the white.
static func flick(a: Animal, every: float, much := 0.75) -> void:
	var beat := a.clock / every
	var u := (beat - floorf(beat)) * every
	if a.chance(floorf(beat) + 0.3) > -0.5:
		a.tilt("tail", Vector3(much * smoothstep(0.0, 0.07, u) * smoothstep(0.34, 0.12, u), 0, 0))


## Stands on its left leg with the right foot held up. At 1 the foot is at its bill.
static func foot_up(a: Animal, k: float) -> void:
	a.tilt("leg_r", Vector3(LIFT, 0, 0) * k)
	a.tilt("shin_leg_r", Vector3(FOLD, 0, 0) * k)
	a.slide("leg_r", Vector3(-0.012, 0, 0.008) * k)
	a.tilt("all", Vector3(0, 0, -0.05 * k))
	a.tilt("body", Vector3(0, 0, 0.05 * k))
	a.slide("all", Vector3(0.026 * k, 0.001, 0))


static func act(a: Animal, what: String, t: float) -> void:
	var small: float = {"moorhen": 0.90, "young": 0.88}.get(KINDS[a.kind].id, 1.0)
	a.swell("all", Vector3.ONE * small)
	match what:
		"go", "run":  # High, careful steps, the toes trailing, and a flick of the tail.
			a.usual(what, t)
			if what == "run":
				bow(a, 0.55, 0.35, -0.80)
				a.tilt("body", Vector3(0.12, 0, 0))
			flick(a, 1.3)
		"habit":  # Picks a reed, holds it up in one foot like a parrot, and nibbles the white end of it.
			a.open_wings(0.0)
			a.breathe()
			var u := fposmod(t, 9.0)
			if KINDS[a.kind].id == "moorhen":  # It pecks at the ground and never holds its food up in a foot.
				var down := Animal.during(u, 0.4, 7.6, 0.7)
				a.tilt("body", Vector3((0.86 + 0.07 * maxf(0.0, sin(u * 7.0))) * down, 0, 0))
				bow(a, 1.05, 0.45, -0.75, down)
				a.tilt("jaw", Vector3(0.14 * maxf(0.0, sin(u * 7.0 + 1.0)) * down, 0, 0))
				flick(a, 1.6, 0.6)
				return
			var pick := smoothstep(0.1, 0.8, u) * smoothstep(1.9, 1.2, u)
			a.tilt("body", Vector3(0.62 * pick, 0, 0))
			bow(a, 0.95, 0.55, 0.20, pick)
			var up := smoothstep(1.3, 2.1, u) * smoothstep(8.6, 7.9, u)
			foot_up(a, up)
			if u > 1.2 and u < 8.3:
				a.show_part("reed", smoothstep(1.2, 1.5, u) * smoothstep(8.3, 8.0, u))
			var eat := up * (0.5 + 0.5 * smoothstep(-0.2, 0.2, sin(u * 1.9 - 0.4)))
			bow(a, 0.30, 0.26, 0.26 + 0.05 * sin(u * 15.0), eat)
			a.tilt("head", Vector3(0, 0.14 * eat, 0))
			a.tilt("jaw", Vector3((0.10 + 0.10 * sin(u * 15.0)) * up, 0, 0))
			flick(a, 2.3, 0.6)
		"gentle":  # Two flicks of the white tail and a step nearer, one foot held up while it thinks.
			a.open_wings(0.0)
			a.breathe()
			var k := Animal.during(t, 0.5, 3.8, 0.7)
			a.slide("all", Vector3(0, 0, 0.075 * k))
			var held := Animal.during(t, 0.5, 3.8, 0.6)
			a.tilt("leg_r", Vector3(-0.88, 0, 0) * held)
			a.tilt("shin_leg_r", Vector3(1.15, 0, 0) * held)
			a.tilt("all", Vector3(0, 0, -0.05 * held))
			a.slide("all", Vector3(0.024 * held, 0, 0))
			for at: float in [0.15, 0.55, 2.4]:
				a.tilt("tail", Vector3(0.8 * smoothstep(at, at + 0.09, t) * smoothstep(at + 0.42, at + 0.15, t), 0, 0))
			bow(a, 0.16, 0.0, -0.10, k)
			a.watch("head", 0.8 * k)
			a.tilt("head", Vector3(0, 0, 0.22 * Animal.during(t, 1.6, 3.2, 0.3)))
		"sleep":  # Down on its feet, bill in the feathers of its back.
			a.open_wings(0.0)
			a.shut = true
			a.breathe("body", 0.025, 0.22)
			var y := -0.040 if KINDS[a.kind].id == "moorhen" else 0.0
			var down := 0.105 + y * 0.8
			a.slide("all", Vector3(0, -down * small, 0))
			for leg: String in ["leg_l", "leg_r"]:
				a.swell(leg, Vector3(1, 1.0 - down / (0.215 + y), 1))
			bow(a, -0.45, -0.55, 0.45)
			a.slide("neck_1", Vector3(0, -0.018, 0))
			a.tilt("head", Vector3(0, 2.75, 0))
		"fly":  # Neck out, shoulders hunched, red feet trailing.
			a.usual(what, t)
			bow(a, 0.75, 0.35, -0.98)
			for side: String in ["l", "r"]:
				a.tilt("leg_" + side, Vector3(0.05, 0, 0))
				a.slide("leg_" + side, Vector3(0, 0.004, -0.030))
				a.tilt("shin_leg_" + side, Vector3(0.85, 0, 0))
		"wary":
			a.usual(what, t)
			bow(a, -0.10, 0.0, 0.10)
			flick(a, 0.9)
		_:  # Looks about, flicks, and now and then grazes.
			a.usual(what, t)
			flick(a, 2.1)
			var beat := a.clock / 6.0
			var u := fposmod(beat, 1.0) * 6.0
			if a.chance(floorf(beat)) > 0.1:
				var k := Animal.during(u, 0.5, 3.6, 0.6) * smoothstep(1.5, 2.5, t)
				a.tilt("body", Vector3(0.60 * k, 0, 0))
				bow(a, 0.95, 0.55 + 0.10 * maxf(0.0, sin(u * 9.0)), 0.15, k)
