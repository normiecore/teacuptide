extends RefCounted
## A southern cassowary: a tall black bell of hair-like feathers on heavy grey legs, a bare blue neck and a tall brown casque.

const KINDS := [
	{"id": "adult", "name": "Adult", "scale": 1.0, "coat": "2a2631", "sheen": "474250", "face": "7fb4c6", "throat": "3a5fb0", "side": "594a9c", "nape": "bc5338", "wattle": "b93a34", "casque": "8a6f50", "casque_low": "5f4a38", "tall": 1.0, "wattles": 1.0, "leg": "7c7a72"},
	{"id": "deep_blue", "name": "Tall-casqued", "scale": 1.10, "coat": "221f2b", "sheen": "3b3a4c", "face": "4d7fb4", "throat": "263f92", "side": "38307c", "nape": "a5405a", "wattle": "a42c3c", "casque": "6b5644", "casque_low": "40332b", "tall": 1.42, "wattles": 1.25, "leg": "66665f"},
	{"id": "half_grown", "name": "Half-grown", "scale": 0.78, "coat": "665244", "sheen": "8d7460", "face": "8ea3a4", "throat": "6f8c9c", "side": "83808f", "nape": "b0785c", "wattle": "bf8474", "casque": "6e5a48", "casque_low": "5c4a3c", "tall": 0.24, "wattles": 0.5, "leg": "8b8064"},
	{"id": "chick", "name": "Striped chick", "scale": 0.29, "coat": "ead9b2", "sheen": "40291d", "face": "a07c5f", "throat": "cdb798", "side": "a98a6c", "nape": "94705a", "wattle": "b98658", "casque": "8a5a3c", "casque_low": "8a5a3c", "tall": 0.0, "wattles": 0.0, "leg": "a08a5e"},
]
const ABOUT := {"size": 1.55, "speed": 0.85, "gait": "strut", "stride": 1.0, "hidden": ["fruit"], "reach": 0.7}


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var s: float = k.scale
	var chick := kind == 3
	var m := a.kit
	var coat := Color(k.coat)
	var sheen := Color(k.sheen)
	var face := Color(k.face)
	var throat := Color(k.throat)
	var side := Color(k.side)
	var nape := Color(k.nape)
	# The coat: one shaggy bell, in loose tiers that point backwards and hang lowest behind.
	var spine := [Vector3(0, 0.56, -0.60), Vector3(0, 0.735, -0.47), Vector3(0, 0.875, -0.18), Vector3(0, 0.885, 0.12), Vector3(0, 0.950, 0.30)]
	var girth := [Vector3(0.045, 0.05, 0.05), Vector3(0.165, 0.16, 0.19), Vector3(0.245, 0.225, 0.275), Vector3(0.220, 0.205, 0.265), Vector3(0.105, 0.115, 0.135)]
	var necks := [Vector3(0, 0.960, 0.235), Vector3(0, 1.130, 0.385), Vector3(0, 1.315, 0.415)]
	var thick := [Vector2(0.125, 0.125), Vector2(0.066, 0.070), Vector2(0.050, 0.054)]
	var skull := Vector3(0, 1.350, 0.440)
	var big := 1.12
	if chick:
		spine = [Vector3(0, 0.66, -0.36), Vector3(0, 0.72, -0.24), Vector3(0, 0.76, -0.04), Vector3(0, 0.79, 0.14), Vector3(0, 0.86, 0.26)]
		girth = [Vector3(0.05, 0.05, 0.05), Vector3(0.150, 0.150, 0.150), Vector3(0.210, 0.200, 0.200), Vector3(0.185, 0.175, 0.185), Vector3(0.090, 0.090, 0.100)]
		necks = [Vector3(0, 0.860, 0.190), Vector3(0, 0.980, 0.270), Vector3(0, 1.090, 0.290)]
		thick = [Vector2(0.105, 0.105), Vector2(0.066, 0.068), Vector2(0.060, 0.062)]
		skull = Vector3(0, 1.120, 0.310)
		big = 1.45
	var scaled := func(list: Array) -> Array: return list.map(func(p: Variant) -> Variant: return p * s)
	a.joint("body", Vector3(0, 0.74, -0.03) * s)
	if chick:
		a.loft(scaled.call(spine), scaled.call(girth), func(u: float, v: float, _p: Vector3) -> Color:
			var up := Figure.up_of(u)
			var line := smoothstep(-0.60, -0.20, cos((u - 0.5) * TAU * 7.0))
			return coat.lerp(sheen, line * smoothstep(-0.75, -0.55, up) * smoothstep(1.0, 0.90, v)), 35, 6)
	else:
		var inner := spine.duplicate()
		inner[0] = Vector3(0, 0.64, -0.50)
		inner[1] = Vector3(0, 0.735, -0.40)
		var slim := girth.duplicate()
		slim[1] = Vector3(0.130, 0.11, 0.17)
		slim[2] = Vector3(0.232, 0.19, 0.275)
		a.loft(scaled.call(inner), scaled.call(slim), coat.darkened(0.12), 9, 6)
		_shaggy(a, scaled.call(spine), scaled.call(girth), s, func(lock: float, drop: float) -> Color:
			return coat.lerp(sheen, (0.15 + 0.85 * lock) * (0.75 - 0.25 * drop)))
	# Neck: feathered at the foot, then bare skin, blue in front and red behind.
	var neck_path: Array = scaled.call(necks)
	a.bend("neck", neck_path, "body")
	a.loft(neck_path, scaled.call(thick), func(u: float, v: float, p: Vector3) -> Color:
		var up := Figure.up_of(u)
		if chick:
			return throat.lerp(nape, smoothstep(-0.7, 0.1, up))
		var skin := throat.lerp(side, smoothstep(-0.45, 0.35, up) * smoothstep(0.95, 0.5, v)).lerp(nape, smoothstep(0.35, 0.80, up) * smoothstep(0.90, 0.66, v)).lerp(face, smoothstep(0.72, 1.0, v))
		return skin.lerp(coat, smoothstep(0.50, 0.38, v - 0.05 * up)), 12, 6)
	# Head: small and wedge-shaped, with a black bill as long as itself.
	a.joint("head", (skull + Vector3(0, -0.030, -0.030)) * s, "neck_2")
	m.glow = Figure.FACE
	var h := func(x: float, y: float, z: float) -> Vector3: return (skull + Vector3(x, y, z) * big) * s
	var hs := s * big
	a.loft([h.call(0, 0, -0.050), h.call(0, 0.010, 0.020), h.call(0, 0.000, 0.085), h.call(0, -0.005, 0.120)],
			[Vector2(0.044, 0.044) * hs, Vector3(0.054, 0.048, 0.050) * hs, Vector3(0.036, 0.034, 0.034) * hs, Vector3(0.024, 0.022, 0.022) * hs], func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				if chick:
					return face.lerp(throat, smoothstep(-0.3, -0.8, up)).lerp(sheen, 0.6 * smoothstep(0.85, 0.98, up))
				return throat.lerp(face, smoothstep(-0.9, -0.1, up)).lerp(Color(k.casque_low), 0.55 * smoothstep(0.80, 1.0, up)), 12, 6)
	var horn := Color("3a3438") if not chick else Color("6e5546")
	var long := 0.100 if not chick else 0.070
	a.loft([h.call(0, 0.004, 0.095), h.call(0, 0.004, 0.095 + long * 0.6), h.call(0, -0.012, 0.100 + long)], [Vector3(0.026, 0.022, 0.006) * hs, Vector3(0.019, 0.015, 0.004) * hs, Vector3(0.006, 0.006, 0.003) * hs], horn, 7, 3)
	if k.tall > 0.0:  # The casque, a flat-sided blade, highest behind the eye and leaning back a little.
		var t: float = k.tall
		m.surf(10, 7, func(u: float, v: float) -> Vector3:
			var up := v * 0.158 * t
			var full := sqrt(maxf(1.0 - pow(v, 3.2), 0.0004))
			var front := lerpf(0.086, 0.022, pow(v, 0.8)) * full
			var behind := lerpf(-0.040, -0.058, v) * full
			var c := cos(u * TAU)
			return h.call(sin(u * TAU) * lerpf(0.038, 0.017, sqrt(v)) * full, 0.026 + up, lerpf(behind, front, 0.5 + 0.5 * c) - 0.012 * v * v),
			func(u: float, v: float, _p: Vector3) -> Color: return Color(k.casque_low).lerp(Color(k.casque), smoothstep(0.0, 0.45, v) * (0.8 + 0.2 * sin(u * TAU * 3.0 + v * 9.0))), true)
	a.joint("jaw", h.call(0, -0.012, 0.080), "head")
	a.loft([h.call(0, -0.004, 0.088), h.call(0, -0.004, 0.095 + long * 0.5), h.call(0, -0.014, 0.094 + long)], [Vector3(0.024, 0.004, 0.014) * hs, Vector3(0.017, 0.003, 0.010) * hs, Vector3(0.005, 0.002, 0.004) * hs], horn.lightened(0.06), 6, 2)
	m.glow = 0.0
	a.on("head")
	a.eyes(h.call(0.043, 0.014, 0.036), 0.0165 * hs * (1.1 if chick else 1.0), Color("a5622c") if not chick else Color("4a2f22"), Vector3(0.88, 0.06, 0.42), 0.62)
	# Two wattles, hanging from the front of the neck.
	if k.wattles > 0.0:
		var w: float = k.wattles
		a.joint("wattle", Vector3(0, 1.225, 0.450) * s, "neck_2")
		for x: float in [-1.0, 1.0]:
			a.loft([Vector3(x * 0.016, 1.235, 0.445) * s, Vector3(x * 0.022, 1.235 - 0.070 * w, 0.478) * s, Vector3(x * 0.024, 1.235 - 0.150 * w, 0.486) * s],
					[Vector2(0.013, 0.012) * s, Vector2(0.015, 0.013) * s, Vector2(0.022, 0.016) * s], Color(k.wattle), 5, 3)
	# A blue plum, there only while it eats.
	a.joint("fruit", h.call(0, -0.006, 0.100 + long * 0.75), "head")
	m.ball(h.call(0, -0.006, 0.100 + long * 0.75), Vector3(0.026, 0.024, 0.030) * hs, Color("3f66b8"), 7, 5)
	# Legs: a feathered thigh, a scaled shank and three heavy toes.
	var leg := Color(k.leg)
	var fat := 1.0 if not chick else 1.12
	for x: float in [-1.0, 1.0]:
		var one := "leg_l" if x < 0.0 else "leg_r"
		var hip := Vector3(x * 0.115, 0.74, -0.03) * s
		var ankle := Vector3(x * 0.125, 0.385, -0.105) * s
		var foot := Vector3(x * 0.130, 0.045, 0.000) * s
		a.joint(one, hip, "all")
		a.loft([hip, Vector3(x * 0.125, 0.60, -0.030) * s, Vector3(x * 0.125, 0.480, -0.075) * s], [0.105 * s, Vector2(0.090, 0.100) * s, 0.040 * s * fat],
				func(u: float, v: float, _p: Vector3) -> Color: return coat.lerp(sheen, 0.3 + 0.3 * sin(u * TAU * 4.0)).lerp(leg, smoothstep(0.86, 0.97, v)) if not chick else coat.lerp(sheen, 0.55 * smoothstep(-0.3, 0.3, sin(u * TAU * 2.0))).lerp(leg, smoothstep(0.86, 0.97, v)), 8, 3)
		m.tube([Vector3(x * 0.125, 0.52, -0.065) * s, ankle], [0.032 * s * fat, 0.034 * s * fat], leg, 6, 1)
		a.joint("shin_" + one, ankle, one)
		var scales := func(_u: float, v: float) -> Color: return leg.darkened(0.10 * (0.5 + 0.5 * sin(v * 44.0)))
		m.ball(ankle, Vector3(0.036, 0.042, 0.040) * s * fat, leg.darkened(0.06), 6, 4)
		m.tube([ankle, ankle.lerp(foot, 0.5), foot], [0.031 * s * fat, 0.026 * s * fat, 0.034 * s * fat], func(u: float, v: float, _p: Vector3) -> Color: return scales.call(u, v), 6, 4)
		a.joint("foot_l" if x < 0.0 else "foot_r", foot, "shin_" + one)
		m.ball(foot + Vector3(0, -0.008, 0.008) * s, Vector3(0.040, 0.034, 0.046) * s, leg, 6, 4)
		for j in 3:  # The middle toe is longest. The inner one has the long claw.
			var out := (j - 1) * 0.075
			var far := 0.165 if j == 1 else 0.115
			var inner := float(j - 1) * x < 0.0
			var tip := foot + Vector3(out, -0.026, far) * s
			var claw := 0.075 if inner else 0.034
			m.tube([foot + Vector3(0, -0.010, 0) * s, foot + Vector3(out * 0.65, -0.016, far * 0.55) * s, tip, tip + Vector3(out * 0.25, -0.010, claw) * s], [0.028 * s, 0.023 * s, 0.017 * s, 0.005 * s],
					func(_u: float, v: float, _p: Vector3) -> Color: return leg.lerp(Color("40393a"), smoothstep(0.68, 0.80, v)), 4, 3)


## The outer coat: long loose locks that fall from the spine to either side, slanting back, and end in a ragged hem.
static func _shaggy(a: Animal, path: Array, sizes: Array, s: float, color: Callable) -> void:
	var nv := 24
	var n := path.size() - 1
	var along := func(t: float, list: Array) -> Vector3:
		var x := clampf(t, 0.0, 1.0) * n
		var i := mini(int(x), n - 1)
		var p: Vector3 = list[i]
		var q: Vector3 = list[i + 1]
		return p.cubic_interpolate(q, list[i - 1] if i > 0 else p * 2.0 - q, list[i + 2] if i + 2 <= n else q * 2.0 - p, x - i)
	a.sheet(12, nv, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var drop := absf(x)
		var lock := float(roundi(v * nv) % 2)
		var c: Vector3 = along.call(v, path)
		var r: Vector3 = along.call(v, sizes)
		var around := drop * PI * 0.62
		var ends := smoothstep(0.0, 0.12, v) * smoothstep(1.0, 0.90, v)
		var out := 1.035 + (0.075 * lock + 0.05 * smoothstep(0.4, 0.9, drop)) * smoothstep(0.10, 0.6, drop) * ends
		out *= lerpf(1.0, 0.72, smoothstep(0.90, 1.0, v))  # Tucked in under the neck.
		var y := cos(around)
		var hem := (0.035 + 0.075 * lock * (0.7 + 0.3 * sin(v * 37.0))) * smoothstep(0.72, 1.0, drop) * (0.4 + 0.6 * ends)
		return c + Vector3(signf(x) * sin(around) * r.x * out, y * (r.y if y > 0.0 else r.z) * out - hem * s, -0.13 * s * lerpf(1.0, drop * drop, smoothstep(0.0, 0.22, v)) * smoothstep(1.0, 0.7, v)),
		func(u: float, v: float, _p: Vector3) -> Color: return color.call(float(roundi(v * nv) % 2), absf(u * 2.0 - 1.0)))


## Bends the knees: 0 stands and 1 sits right down on its shanks.
static func _crouch(a: Animal, k: float) -> void:
	var s: float = KINDS[a.kind].scale
	a.slide("all", Vector3(0, -0.350 * sin(k * PI * 0.5) * s, 0))
	for one: String in ["l", "r"]:
		var back := 0.20 * k + 0.50 * sin(k * PI)
		var fold := -1.45 * k - 0.55 * sin(k * PI)
		a.tilt("leg_" + one, Vector3(back, 0, 0))
		a.tilt("shin_leg_" + one, Vector3(fold, 0, 0))
		a.tilt("foot_" + one, Vector3(-back - fold, 0, 0))


static func act(a: Animal, what: String, t: float) -> void:
	var s: float = KINDS[a.kind].scale
	match what:
		"go", "run":  # Slow and deliberate: each foot is folded, lifted high, held a moment and set down flat.
			var stride := 1.0 * s
			var much := clampf(a.pace * 3.0, 0.0, 1.0)
			for one: String in ["l", "r"]:
				var k := fposmod(a.way / stride + (0.0 if one == "l" else 0.5), 1.0)
				var ground := k < 0.6
				var x := lerpf(0.30, -0.30, k / 0.6) if ground else lerpf(-0.30, 0.30, smoothstep(0.0, 1.0, (k - 0.6) / 0.4))
				var up := 0.0 if ground else pow(sin((k - 0.6) / 0.4 * PI), 0.8)
				var leg := -asin(x / 0.74) - 0.85 * up
				var shin := 1.60 * up
				a.tilt("leg_" + one, Vector3(leg * much, 0, 0))
				a.tilt("shin_leg_" + one, Vector3(shin * much, 0, 0))
				a.tilt("foot_" + one, Vector3((-leg - shin + 0.75 * up) * much, 0, 0))
			var k2 := fposmod(a.way / stride * 2.0, 1.0)  # Both feet are at the ends of their reach at the change of step.
			a.slide("all", Vector3(0, (-0.040 + 0.030 * sin(k2 * PI)) * s * much, 0))
			var side := sin(a.way / stride * TAU)
			a.tilt("body", Vector3(0.05, 0, 0.022 * side))
			var nod := sin(a.way / stride * TAU * 2.0)
			a.tilt("neck_1", Vector3(0.10 + 0.05 * nod, 0, -0.02 * side))
			a.tilt("head", Vector3(-0.13 - 0.05 * nod, 0, 0))
			a.tilt("wattle", Vector3(0.10 * nod, 0, 0.10 * side))
		"habit":  # Finds a blue plum, lifts it, throws its head back and swallows it whole.
			var c := fposmod(t, 6.0)
			var down := Animal.during(c, 0.2, 2.2, 0.8)
			var back := Animal.during(c, 2.2, 4.3, 0.5)
			var gulp := Animal.during(c, 2.9, 4.0, 0.3)
			_crouch(a, 0.42 * down)
			a.tilt("body", Vector3(0.74 * down - 0.10 * back, 0, 0))
			a.tilt("neck_1", Vector3(0.84 * down - 0.10 * back, 0, 0))
			a.tilt("neck_2", Vector3(0.62 * down - 0.22 * back, 0, 0))
			a.tilt("head", Vector3(-0.50 * down - 0.62 * back, 0, 0.0))
			a.tilt("wattle", Vector3(-1.2 * down + 0.45 * back, 0, 0))
			a.tilt("jaw", Vector3(0.16 * Animal.during(c, 0.9, 1.7, 0.25) + 0.10 * Animal.during(c, 1.3, 2.8, 0.2) + 0.34 * Animal.during(c, 2.6, 3.4, 0.2), 0, 0))
			if c > 1.0 and c < 3.4:
				a.show_part("fruit", smoothstep(1.0, 1.2, c) * smoothstep(3.4, 3.2, c))
				a.slide("fruit", Vector3(0, 0.004, -0.120 * smoothstep(2.75, 3.2, c)) * s)
			a.swell("neck_2", Vector3(1.0 + 0.10 * gulp, 1.0, 1.0 + 0.10 * gulp))
			if c > 4.6:
				a.glance("head", 0.5, 1.6)
		"gentle":  # Stands tall, looks with one eye and then the other, and lowers its head to you.
			a.breathe()
			var k := Animal.during(t, 0.0, 3.6, 0.6)
			var bow := Animal.during(t, 2.0, 3.6, 0.55)
			var tall := k - bow
			var eye := lerpf(-0.95, 0.95, smoothstep(1.0, 1.25, t)) * Animal.during(t, 0.1, 2.3, 0.3)
			a.tilt("body", Vector3(-0.12 * tall + 0.24 * bow, 0, 0))
			a.tilt("neck_1", Vector3(-0.05 * tall + 0.62 * bow, eye * 0.25, 0))
			a.tilt("neck_2", Vector3(-0.10 * tall + 0.42 * bow, eye * 0.2, 0))
			a.tilt("head", Vector3(0.15 * tall - 0.50 * bow, eye * 0.6, 0.0))
			a.tilt("wattle", Vector3(-0.8 * bow, 0, 0.10 * eye))
		"sleep":  # Down on its shanks, neck sunk into its feathers.
			a.shut = true
			_crouch(a, 1.0)
			a.breathe("body", 0.018, 0.2)
			a.slide("body", Vector3(0, -0.10, 0) * s)
			a.tilt("neck_1", Vector3(-0.42, 0, 0))
			a.tilt("neck_2", Vector3(0.75, 0, 0))
			a.tilt("head", Vector3(0.10, 0, 0.06))
			a.tilt("wattle", Vector3(-0.45, 0, 0))
		"wary":
			a.tilt("neck_1", Vector3(-0.10, 0, 0))
			a.watch("head", 0.8, 0.9)
		_:
			a.breathe("body", 0.010, 0.28)
			a.glance("neck_1", 0.28, 3.4, 0.04)
			a.glance("head", 0.6, 3.4, 0.10)
			a.watch("head", 0.5 * a.ease_, 0.9)
