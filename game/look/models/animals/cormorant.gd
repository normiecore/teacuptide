extends RefCounted
## A cormorant: upright on webbed feet, with a stiff tail, a snaky neck and a hook on its bill. Its feathers let the water in, so
## it stands about with its wings hung out. The darter is a cousin with a neck like a snake, a dagger for a bill and silver wings.

const KINDS := [
	{"id": "little_pied", "name": "Little pied", "coat": "26232b", "wing": "2f2c34", "edge": "24212a", "belly": "f4efe4", "bill": "cda04a", "ridge": "6a5836", "skin": "d6a83e", "eye": "6d5a44", "legs": "302c33", "big": 0.84, "bill_long": 0.056},
	{"id": "little_black", "name": "Little black", "coat": "25292b", "wing": "353e3c", "edge": "1f2325", "belly": "25292b", "bill": "7f8389", "ridge": "50535b", "skin": "4b5057", "eye": "3f9c86", "legs": "2b292f", "big": 0.88, "bill_long": 0.074},
	{"id": "pied", "name": "Pied", "coat": "25232b", "wing": "33323a", "edge": "221f27", "belly": "f4efe4", "bill": "a59d8d", "ridge": "77706a", "skin": "db9440", "eye": "3f9a78", "legs": "2b292f", "big": 1.05, "bill_long": 0.088},
	{"id": "great", "name": "Great", "coat": "282a33", "wing": "50463f", "edge": "26232a", "belly": "282a33", "bill": "a39c90", "ridge": "66615e", "skin": "d9ab3c", "eye": "4aa07c", "legs": "2b292f", "big": 1.14, "bill_long": 0.082},
	{"id": "darter", "name": "Darter", "coat": "2d2a2e", "wing": "2d2a2e", "edge": "c9c6bd", "belly": "2d2a2e", "bill": "d0ae5e", "ridge": "b7954c", "skin": "d2b45c", "eye": "e0b63c", "legs": "a68d84", "big": 1.06, "bill_long": 0.092},
]
const ABOUT := {"size": 0.55, "speed": 0.28, "gait": "waddle", "stride": 0.13, "flap": {"rate": 3.4, "high": 0.55, "low": 0.50, "glide": 0.15}, "perch": true, "reach": 0.7}


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var coat := Color(k.coat)
	var wing := Color(k.wing)
	var edge := Color(k.edge)
	var belly := Color(k.belly)
	var bill := Color(k.bill)
	var ridge := Color(k.ridge)
	var skin := Color(k.skin)
	var white := Color("f4efe4")
	var pale: bool = k.id in ["little_pied", "pied"]
	var little: bool = k.id == "little_pied"
	var darter: bool = k.id == "darter"
	var great: bool = k.id == "great"
	var fat := 0.90 if darter or k.id == "little_black" else 1.0
	var m := a.kit
	m.glow = -2.51  # Without the clay specks, which look like dirt on a white front.
	# Body and neck in one, from the rump to the nape.
	var neck := [Vector3(0, 0.338, 0.034), Vector3(0, 0.392, 0.056), Vector3(0, 0.447, 0.046), Vector3(0, 0.496, 0.050)]
	var thick := [0.044, 0.034, 0.0275, 0.0245, 0.0230]
	if great:
		thick = [0.049, 0.039, 0.0320, 0.0290, 0.0265]
	if darter:
		neck = [Vector3(0, 0.335, 0.032), Vector3(0, 0.418, 0.074), Vector3(0, 0.496, 0.014), Vector3(0, 0.574, 0.036)]
		thick = [0.034, 0.0195, 0.0165, 0.0150, 0.0145]
	var top: Vector3 = neck[3]
	a.joint("body", Vector3(0, 0.130, -0.030))
	a.joint("neck_1", neck[0], "body")
	a.joint("neck_2", neck[1], "neck_1")
	a.joint("neck_3", neck[2], "neck_2")
	var one: int = a.names["body"]
	a._from_here(Figure._along.bind([Vector3(0, 0.098, -0.092), Vector3(0, 0.275, 0.006)] + neck, PackedInt32Array([one, one, one, a.names["neck_1"], a.names["neck_2"], a.names["neck_3"]])))
	var chestnut := Color("7d4c38")
	a.loft([Vector3(0, 0.098, -0.092), Vector3(0, 0.155, -0.058), Vector3(0, 0.225, -0.018), Vector3(0, 0.290, 0.012)] + neck + [top + Vector3(0, 0.010, 0.016)],
			[Vector2(0.038 * fat, 0.030), Vector2(0.073 * fat, 0.062), Vector3(0.081 * fat, 0.064, 0.070), Vector3(0.066 * fat, 0.052, 0.060)] + thick,
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				if pale:
					var line := lerpf(0.0, 0.58 if little else 0.42, smoothstep(0.30, 0.40, p.y))
					if not little:  # The pied one's black comes forward over the thigh.
						line -= 0.75 * smoothstep(0.155, 0.125, p.y) * smoothstep(0.075, 0.105, p.y)
					return belly.lerp(coat, smoothstep(-0.10, 0.10, up - line))
				if darter:  # Chestnut down the front, and a white line from the cheek.
					var c := coat.lerp(chestnut, smoothstep(-0.25, -0.6, up) * smoothstep(0.36, 0.44, p.y))
					return c.lerp(white, smoothstep(0.34, 0.16, absf(up + 0.02)) * smoothstep(0.495, 0.52, p.y))
				return coat.lightened(0.035 * maxf(0.0, sin(v * 90.0 + sin(u * TAU * 5.0)))), 13, 21)
	# Head: long and flat, no wider than it must be, running into the bill.
	a.joint("head", top + Vector3(0, 0.002, 0.004), "neck_3")
	m.glow = Figure.FACE
	var h := 0.72 if darter else (1.06 if great else 1.0)
	a.loft([top + Vector3(0, 0.008, -0.014) * h, top + Vector3(0, 0.017, 0.020) * h, top + Vector3(0, 0.010, 0.062) * h],
			[Vector2(0.0250, 0.0245) * h, Vector3(0.0310, 0.0285, 0.0275) * h, Vector3(0.0150, 0.0135, 0.0135) * h],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var z := (p.z - top.z) / h
				var c := coat
				if pale:
					c = belly.lerp(coat, smoothstep(0.52, 0.70, up + 0.10 * smoothstep(0.0, -0.03, z)))
				if great:  # A white strap round the chin, behind the yellow.
					c = c.lerp(white, smoothstep(0.004, 0.012, z) * smoothstep(0.10, -0.12, up))
				if darter:
					c = coat.lerp(chestnut, smoothstep(-0.45, -0.75, up)).lerp(white, smoothstep(0.42, 0.22, absf(up + 0.26)) * smoothstep(0.036, 0.028, z))
				var bare := smoothstep(0.030, 0.038, z) * smoothstep(0.62, 0.42, up)
				if great:
					bare = maxf(bare, smoothstep(0.022, 0.030, z) * smoothstep(0.2, 0.0, up))
				if k.id == "pied":  # Only a spot before the eye.
					bare = smoothstep(0.034, 0.040, z) * smoothstep(0.58, 0.48, up) * smoothstep(-0.35, -0.15, up)
				return c.lerp(skin, bare), 12, 9)
	if little:  # A short crest on the brow.
		a.loft([top + Vector3(0, 0.030, 0.030), top + Vector3(0, 0.044, 0.006), top + Vector3(0, 0.040, -0.018)], [Vector2(0.010, 0.006), Vector2(0.015, 0.010), Vector2(0.005, 0.004)], coat, 6, 4)
	var from := top + Vector3(0, 0.012, 0.056) * h
	var far: float = k.bill_long
	var bh := (0.92 if darter else 1.0) * (0.90 if k.id == "little_black" else 1.0) * (1.10 if great else 1.0)
	if darter:
		a.loft([from, from + Vector3(0, -0.001, far * 0.5), from + Vector3(0, -0.003, far)], [Vector3(0.0105, 0.0095, 0.004), Vector3(0.0062, 0.0060, 0.003), Vector3(0.0014, 0.0014, 0.0014)], ridge, 8, 5)
	else:
		a.loft([from, from + Vector3(0, -0.003, far * 0.50), from + Vector3(0, -0.003, far * 0.86), from + Vector3(0, -0.011, far * 1.02)],
				[Vector3(0.0125, 0.0115, 0.0045) * bh, Vector3(0.0085, 0.0070, 0.0040) * bh, Vector3(0.0068, 0.0062, 0.0040) * bh, Vector3(0.0022, 0.0040, 0.0040)],
				func(u: float, v: float, _p: Vector3) -> Color: return bill.lerp(ridge, maxf(smoothstep(0.3, 0.8, Figure.up_of(u)), smoothstep(0.86, 0.97, v))), 7, 7)
	a.joint("jaw", from + Vector3(0, -0.006, -0.006), "head")
	a.loft([from + Vector3(0, -0.007, -0.004), from + Vector3(0, -0.009, far * 0.48), from + Vector3(0, -0.0075, far * 0.90)], [Vector3(0.0118, 0.004, 0.0080) * bh, Vector3(0.0078, 0.003, 0.0050) * bh, Vector3(0.0030, 0.0020, 0.0028)],
			func(_u: float, v: float, _p: Vector3) -> Color: return (skin if not k.id == "pied" else bill).lerp(bill, smoothstep(0.05, 0.3, v)), 8, 5)
	a.on("head")
	if k.id == "pied":  # A ring of blue skin round each eye.
		for s: float in [-1.0, 1.0]:
			m.ball(top + Vector3(0.0225 * s, 0.0235, 0.0300), Vector3(0.0062, 0.0124, 0.0126), Color("4f7fb0"), 8, 4)
	a.eyes(top + Vector3(0.0222, 0.0235, 0.030) * h, 0.0098 if not darter else 0.0085, Color(k.eye), Vector3(0.88, 0.08, 0.44), 0.58)
	m.glow = -2.51
	# Wings folded down the back. Each feather has a dark rim, except a darter's, which has a silver streak.
	var silver := func(along: float, across: float) -> float:
		return smoothstep(0.35, 0.8, sin(across * 34.0)) * smoothstep(0.04, 0.12, along) * smoothstep(0.80, 0.60, along + across * 0.15)
	a.joint("folded", Vector3(0, 0.30, 0), "body")
	for s: float in [-1.0, 1.0]:
		a.loft([Vector3(0.050 * s, 0.320, 0.006), Vector3(0.079 * s * fat, 0.255, -0.034), Vector3(0.060 * s * fat, 0.165, -0.092), Vector3(0.012 * s, 0.075, -0.146)],
				[Vector2(0.018, 0.026), Vector2(0.021, 0.056), Vector2(0.026, 0.042), Vector2(0.008, 0.012)],
				func(u: float, v: float, _p: Vector3) -> Color:
					if darter:
						return coat.lerp(edge, 0.9 * smoothstep(0.1, 0.7, sin(u * TAU * 5.0)) * smoothstep(0.03, 0.12, v) * smoothstep(0.86, 0.70, v))
					var row := sin(v * 30.0 + absf(sin(u * TAU * 2.0)) * 0.9)
					return wing.lerp(edge, smoothstep(0.0, 0.8, row)).lerp(coat, smoothstep(0.66, 0.80, v)), 12 if darter else 8, 8 if darter else 12)
	for s: float in [-1.0, 1.0]:
		Plumage.spread(a, s, Vector3(0.040, 0.310, 0.004), 0.40, 0.200, func(along: float, across: float, _p: Vector3) -> Color:
			if darter:
				return coat.lerp(edge, 0.9 * silver.call(along, across) * smoothstep(0.62, 0.5, across))
			var c := wing.lerp(edge, smoothstep(0.0, 0.8, sin(across * 24.0 + absf(sin(along * 30.0)) * 1.6)))
			return c.lerp(coat, maxf(smoothstep(0.45, 0.58, across), smoothstep(0.55, 0.68, along))).lightened(0.05 * smoothstep(0.5, 1.0, sin(along * 75.0)) * smoothstep(0.5, 0.7, across)),
			0.60, 0.16, 0, 12, 4)
		Plumage.leg(a, s, Vector3(0.040, 0.100, -0.030), Vector3(0.046, 0, 0.004), 0.0105, 0.066, Color(k.legs), 0.0, null, true)
		var thigh := belly if little else coat
		a.loft([Vector3(0.038 * s, 0.150, -0.034), Vector3(0.042 * s, 0.108, -0.034), Vector3(0.0415 * s, 0.066, -0.032)], [Vector2(0.030, 0.034), Vector2(0.027, 0.030), Vector2(0.0125, 0.013)], thigh, 7, 3)
	# A long stiff tail, for leaning on.
	var long := 1.35 if darter else (1.12 if little else 1.0)
	Plumage.tail(a, Vector3(0, 0.120, -0.085), Vector3(0, 0.120, -0.085) + Vector3(0, -0.085 / long, -0.125) * long, 0.050, 0.082 if not darter else 0.105, func(x: float, y: float, _p: Vector3) -> Color:
		return coat.lightened(0.06 * maxf(0.0, sin(x * 38.0))).lerp(Color("b9a894"), smoothstep(0.93, 1.0, y) * (0.8 if darter else 0.0)), 0.6, 6, 3)


## Bends the three neck joints and the head.
static func bow(a: Animal, neck: Vector3, head: float, k := 1.0) -> void:
	for i in 3:
		a.tilt("neck_%d" % (i + 1), Vector3(neck[i] * k, 0, 0))
	a.tilt("head", Vector3(head * k, 0, 0))


## Wings hung out to dry, upright like washing: `k` is how far out, `up` lifts them and `shake` rattles them.
static func hang(a: Animal, k: float, up := 0.0, shake := 0.0) -> void:
	a.swell("folded", Vector3.ONE * maxf(1.0 - smoothstep(0.0, 0.35, k), 0.001))
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		a.swell("wing_" + side, Vector3.ONE * maxf(smoothstep(0.05, 0.85, k), 0.001))
		var turned := Basis(Vector3.BACK, s * (0.30 + up + shake * 0.9 - 0.8 * (1.0 - k))) * Basis(Vector3.UP, s * (0.10 + 0.9 * (1.0 - k))) * Basis(Vector3.RIGHT, -1.22 + shake)
		a.tilt("wing_" + side, turned.get_euler())
		a.tilt("tip_" + side, Vector3(0, s * (0.20 + 1.3 * (1.0 - k)), -s * 0.10 + s * shake * 0.8))


static func act(a: Animal, what: String, t: float) -> void:
	var darter: bool = KINDS[a.kind].id == "darter"
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].big))
	match what:
		"habit":  # Wings out. It turns a little to keep them to the sun, and now and then shakes them.
			var u := fposmod(t, 6.5)
			var shake := Animal.during(u, 3.2, 4.3, 0.3) * sin(t * 38.0) * 0.13
			hang(a, smoothstep(0.0, 0.9, t), 0.05 * sin(t * 0.9), shake)
			var sun := lerpf(-0.30, 0.30, smoothstep(1.6, 2.6, fposmod(t, 13.0)) * smoothstep(9.6, 8.6, fposmod(t, 13.0))) * smoothstep(0.0, 0.9, t)
			a.tilt("body", Vector3(-0.04, sun, 0))
			a.tilt("tail", Vector3(0, 0, shake * 1.5))
			bow(a, Vector3(-0.08, 0.04, 0.0), -0.12)
			a.glance("head", 0.75, 2.1, 0.08)
		"gentle":  # Folds up, runs its bill through its breast, and looks at you sideways.
			hang(a, 0.75 * smoothstep(0.0, 0.25, t) * smoothstep(1.0, 0.35, t))
			var k := Animal.during(t, 0.7, 2.3, 0.45)
			bow(a, Vector3(0.0, 0.62, 0.72) if not darter else Vector3(0.1, 0.95, 0.75), 1.05, k)
			a.tilt("neck_2", Vector3(0, 0.45 * k, 0))
			a.tilt("head", Vector3(0.10 * sin(t * 15.0) * k, 0.25 * k, 0.12 * sin(t * 7.5) * k))
			var see := Animal.during(t, 2.0, 3.8, 0.45)
			a.tilt("head", Vector3(-0.06, 1.05, 0.0) * see)
			a.tilt("neck_3", Vector3(0, 0.15, 0.16) * see)
		"sleep":  # Bill laid along its back.
			a.open_wings(0.0)
			a.shut = true
			a.breathe("body", 0.022, 0.2)
			if darter:
				bow(a, Vector3(-0.35, -1.25, 0.20), 1.00)
			else:
				bow(a, Vector3(-0.35, -0.75, -0.10), 0.72)
			a.slide("neck_1", Vector3(0, -0.026, 0.0))
			a.tilt("head", Vector3(0, 2.75, 0))
		"fly":  # Flat out, neck stretched, feet under the tail.
			a.usual(what, t)
			a.tilt("body", Vector3(1.02, 0, 0))
			for wing: String in ["wing_l", "wing_r"]:
				a.tilt(wing, Vector3(-1.02, 0, 0))
			bow(a, Vector3(-0.05, 0.62, -0.10) if not darter else Vector3(-0.10, 1.10, -0.75), -1.36 if not darter else -1.12)
			a.tilt("tail", Vector3(-0.42, 0, 0))
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.42, 0, 0))
				a.slide(leg, Vector3(0, 0.022, -0.035))
		"go", "run":
			a.usual(what, t)
			a.tilt("body", Vector3(0.10, 0.06 * sin(a.way / float(a.about.stride) * TAU), 0))
			bow(a, Vector3(0.02, 0.0, 0.0), -0.12)
		"wary":
			a.usual(what, t)
			bow(a, Vector3(-0.10, -0.12, 0.10), 0.10)
		_:  # Stands, looks about, and sinks its neck between its shoulders when nothing is going on.
			a.usual(what, t)
			var beat := a.clock / 7.0
			var low := lerpf(maxf(a.chance(floorf(beat) - 1.0), 0.0), maxf(a.chance(floorf(beat)), 0.0), smoothstep(0.0, 0.10, fposmod(beat, 1.0)))
			bow(a, Vector3(-0.30, 0.42, 0.10), -0.22, minf(low * 1.6, 1.0) * smoothstep(1.5, 3.0, t))
