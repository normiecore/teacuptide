extends RefCounted
## A tree-kangaroo. It sits up on its haunches on a bough at y = 0, the way any kangaroo sits: heavy hips, long feet out in
## front, small hands held at a pale chest, a long nose and ears that stand up. The thick tail hangs down below the bough,
## and on the ground it is carried up behind. From across the pool that outline has to say kangaroo, because hunched over
## with its hands on the bough it was taken for a monkey. The ears are a little longer than a real one's for that reason.

const KINDS := [
	{"id": "lumholtz", "name": "Lumholtz's", "back": "8d8375", "rump": "a0957f", "belly": "e6dabb", "crown": "7d7264", "face": "4c423d", "nose": "332c2b",
		"band": "ded3b4", "ear": "6b6054", "in": "c39d8c", "arm": "85796a", "hand": "2c2625", "leg": "a3977f", "foot": "2c2625", "tail": "857c6e", "under": "2f2826"},
	{"id": "goodfellow", "name": "Goodfellow's", "back": "8f5539", "rump": "9a603f", "belly": "ecd9ad", "crown": "85503a", "face": "a08676", "nose": "6d5650",
		"cheek": "d6ac60", "ear": "8a6250", "in": "cda090", "arm": "9a6038", "hand": "cfa254", "leg": "93573a", "foot": "cfa254", "tail": "87523a", "under": "9a6846",
		"stripe": "e0b45c", "ring": "dcb670"},
	{"id": "bennett", "name": "Bennett's", "back": "6b5343", "rump": "8a705a", "belly": "d3b48a", "crown": "8a5844", "face": "a39a90", "nose": "8b8279",
		"cheek": "a5703f", "ear": "5d4a40", "in": "a38376", "arm": "977853", "hand": "2a2423", "leg": "745f4f", "foot": "2a2423", "tail": "b8936c", "under": "2c2523"},
	{"id": "golden", "name": "Golden-mantled", "back": "86482f", "rump": "7d432f", "belly": "e6cfa4", "crown": "d3a35e", "face": "e0b3a0", "nose": "d49c8c",
		"cheek": "e3b05c", "mantle": "d3a35e", "ear": "f1e8d8", "in": "ecc5b6", "arm": "9c5a38", "hand": "dba85a", "leg": "894a31", "foot": "dba85a", "tail": "84482f", "under": "93583c",
		"stripe": "e2b55e", "ring": "ecdcb8"},
	{"id": "dingiso", "name": "Dingiso", "back": "2e2829", "rump": "332c2c", "belly": "f1ebe0", "crown": "2e2829", "face": "332c2c", "nose": "3a3232",
		"star": "f1ebe0", "ear": "2e2829", "in": "7d6660", "arm": "302a2a", "hand": "292324", "leg": "332c2c", "foot": "292324", "tail": "302a2a", "under": "302a2a"},
]
const ABOUT := {"size": 0.70, "coat": "fur", "speed": 0.7, "stride": 0.42, "gait": "hop", "perch": true, "hidden": ["leaf"], "reach": 0.7}

const TRUNK := [Vector3(0, 0.130, -0.110), Vector3(0, 0.215, -0.085), Vector3(0, 0.345, -0.050), Vector3(0, 0.470, -0.005), Vector3(0, 0.555, 0.030)]
const GIRTH := [Vector2(0.150, 0.120), Vector2(0.192, 0.168), Vector2(0.168, 0.150), Vector2(0.126, 0.110), Vector2(0.086, 0.078)]
const TAIL := [Vector3(0, 0.140, -0.190), Vector3(0, -0.050, -0.290), Vector3(0, -0.300, -0.315), Vector3(0, -0.560, -0.270)]


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var back := Color(k.back)
	var rump := Color(k.rump)
	var belly := Color(k.belly)
	var crown := Color(k.crown)
	var face := Color(k.face)
	var m := a.kit
	# A heavy ball, low in the hips, in one curve from the tail to the crown.
	a.joint("body", Vector3(0, 0.14, -0.10))
	a.loft(TRUNK, GIRTH, func(u: float, v: float, p: Vector3) -> Color:
		var up := Figure.up_of(u)
		var c := rump.lerp(back, smoothstep(0.15, 0.55, v))
		if k.has("mantle"):
			c = c.lerp(Color(k.mantle), smoothstep(0.62, 0.80, v))
		elif k.id == "bennett":
			c = c.lerp(crown, smoothstep(0.66, 0.90, v))
		c = c.lightened(0.05 * sin(p.y * 90.0 + p.x * 60.0) * sin(p.z * 80.0) + 0.03)
		return belly.lerp(c, smoothstep(-0.20, 0.15, up)), 14, 9)
	if k.has("stripe"):  # Two gold lines, one each side of the backbone.
		for s: float in [-1.0, 1.0]:
			var line := []
			for i in 5:
				line.append(_on_skin(TRUNK, GIRTH, lerpf(0.02, 0.84, i / 4.0), 0.5 + s * lerpf(0.040, 0.066, sin(i / 4.0 * PI))))
			a.loft(line, [0.007, 0.015, 0.017, 0.015, 0.007], Color(k.stripe), 4, 5)
	# Head: narrow, with a long straight nose, held level.
	a.joint("head", Vector3(0, 0.560, 0.030), "body")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.632, -0.020), Vector3(0, 0.640, 0.060), Vector3(0, 0.618, 0.140), Vector3(0, 0.594, 0.208), Vector3(0, 0.584, 0.242)],
			[Vector2(0.080, 0.074), Vector2(0.108, 0.094), Vector3(0.086, 0.070, 0.074), Vector3(0.058, 0.049, 0.054), Vector3(0.048, 0.039, 0.043)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var ahead := p.z + (p.y - 0.64) * -0.25 + 0.02
				var c := crown.lerp(face, smoothstep(0.100, 0.135, ahead)).lerp(Color(k.nose), smoothstep(0.200, 0.245, ahead))
				if k.has("cheek"):
					c = c.lerp(Color(k.cheek), smoothstep(0.05, -0.55, up) * smoothstep(0.185, 0.14, p.z))
				if k.has("band"):  # A pale bonnet edge, over the brow, down the cheeks and under the chin.
					c = c.lerp(Color(k.band), smoothstep(0.022, 0.012, absf(ahead - 0.108)))
				if k.has("star"):
					c = c.lerp(Color(k.star), maxf(smoothstep(0.018, 0.009, absf(p.z - 0.195)), smoothstep(-0.55, -0.85, up)))
				return c, 14, 10)
	if k.has("star"):
		m.ball(Vector3(0, 0.710, 0.098), Vector3(0.020, 0.012, 0.022), Color(k.star), 7, 5)
	m.ball(Vector3(0, 0.608, 0.272), Vector3(0.028, 0.019, 0.015), Color("8d5f58") if k.id == "golden" else Figure.DARK, 7, 4)
	m.tube([Vector3(-0.051, 0.572, 0.232), Vector3(-0.025, 0.555, 0.272), Vector3(0, 0.563, 0.282), Vector3(0.025, 0.555, 0.272), Vector3(0.051, 0.572, 0.232)],
			[0.003, 0.004, 0.004, 0.004, 0.003], Color("4a3530") if k.id != "lumholtz" else Color("17120f"), 4, 7)
	m.glow = 0.0
	for s: float in [-1.0, 1.0]:
		a.joint("ear_l" if s < 0 else "ear_r", Vector3(s * 0.052, 0.700, 0.020), "head")
		a.loft([Vector3(s * 0.052, 0.690, 0.018), Vector3(s * 0.074, 0.752, 0.010), Vector3(s * 0.092, 0.808, 0.004)], [Vector2(0.030, 0.018), Vector2(0.043, 0.019), Vector2(0.026, 0.012)], Color(k.ear), 7, 4)
		m.ball(Vector3(s * 0.079, 0.752, 0.024), Vector3(0.026, 0.042, 0.010), Color(k["in"]), 6, 4)
	a.on("head")
	a.eyes(Vector3(0.085, 0.654, 0.108), 0.0230, null, Vector3(0.74, 0.16, 0.62))
	# Strong arms, bent, with the hands together in front of the chest.
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0 else "r"
		a.joint("arm_" + side, Vector3(s * 0.090, 0.480, 0.020), "body")
		a.joint("fore_" + side, Vector3(s * 0.146, 0.345, 0.050), "arm_" + side)
		a.share("arm_" + side, "fore_" + side, func(p: Vector3) -> float: return smoothstep(0.045, 0.085, p.z))
		a.loft([Vector3(s * 0.082, 0.490, 0.010), Vector3(s * 0.130, 0.415, 0.030), Vector3(s * 0.146, 0.345, 0.062), Vector3(s * 0.112, 0.325, 0.140), Vector3(s * 0.062, 0.335, 0.205)],
				[0.050, 0.050, 0.044, 0.036, 0.029], func(_u: float, v: float, _p: Vector3) -> Color:
					var c := Color(k.arm)
					if k.has("mantle"):
						c = Color(k.mantle).lerp(c, smoothstep(0.1, 0.35, v))
					return c.lerp(Color(k.hand), smoothstep(0.72, 0.82, v)), 7, 8)
		a.on("fore_" + side)
		m.ball(Vector3(s * 0.050, 0.326, 0.222), Vector3(0.030, 0.034, 0.027), Color(k.hand), 6, 4)
		for i in 3:
			m.ball(Vector3(s * 0.046 + (i - 1) * 0.017, 0.294, 0.236), Vector3(0.0060, 0.021, 0.0070), Color("3a3130"), 4, 3)
	a.joint("leaf", Vector3(0.046, 0.318, 0.236), "fore_r")
	a.sheet(3, 5, func(u: float, v: float) -> Vector3: return Vector3(0.040 + (u - 0.5) * 0.090 * sin(PI * clampf(v + 0.04, 0.0, 1.0)), 0.330 - v * 0.050, 0.245 + v * 0.140 - absf(u - 0.5) * 0.02), Color("7b9446"))
	# Big haunches, the knees up, and long feet flat along the bough and out over the edge of it.
	for s: float in [-1.0, 1.0]:
		a.joint("leg_l" if s < 0 else "leg_r", Vector3(s * 0.125, 0.140, -0.090), "all")
		a.loft([Vector3(s * 0.122, 0.150, -0.130), Vector3(s * 0.158, 0.175, -0.040), Vector3(s * 0.166, 0.205, 0.075)], [0.110, 0.124, 0.066], Color(k.leg).lerp(rump, 0.35), 9, 4)
		a.loft([Vector3(s * 0.168, 0.200, 0.085), Vector3(s * 0.168, 0.110, 0.015), Vector3(s * 0.160, 0.045, -0.050)], [0.056, 0.044, 0.038], func(_u: float, v: float, _p: Vector3) -> Color: return Color(k.leg).lerp(Color(k.foot), smoothstep(0.6, 0.85, v)), 6, 3)
		a.loft([Vector3(s * 0.158, 0.036, -0.075), Vector3(s * 0.160, 0.032, 0.090), Vector3(s * 0.154, 0.026, 0.265)], [Vector2(0.038, 0.036), Vector2(0.047, 0.030), Vector2(0.036, 0.021)], Color(k.foot), 7, 3)
	# Thick and furry and nearly even: a real one's doesn't taper as a ground kangaroo's does.
	a.bend("tail", TAIL, "body")
	a.loft(TAIL, [0.074, 0.060, 0.056, 0.048], func(u: float, v: float, _p: Vector3) -> Color:
		var up := -Figure.up_of(u)  # It hangs, so its upper side is turned away from the bough.
		var c := Color(k.tail)
		if k.has("ring"):
			return c.lerp(Color(k.ring), smoothstep(-0.1, 0.35, sin(v * TAU * 6.0 - 0.6)) * smoothstep(0.08, 0.16, v))
		if k.id == "bennett":
			c = Color("8f5a3c").lerp(Color(k.under), smoothstep(0.16, 0.20, v)).lerp(c, smoothstep(0.32, 0.37, v))
		return Color(k.under).lerp(c, smoothstep(-0.25, 0.10, up) * smoothstep(0.80, 0.66, v)), 5 if k.has("ring") else 7, 18 if k.has("ring") else 11)


## A place on the skin of a loft: `t` along it and `u` round it.
static func _on_skin(path: Array, sizes: Array, t: float, u: float) -> Vector3:
	var x := clampf(t, 0.0, 1.0) * (path.size() - 1)
	var i := mini(int(x), path.size() - 2)
	var last := path.size() - 1
	var a: Vector3 = path[i]
	var b: Vector3 = path[i + 1]
	var c := a.cubic_interpolate(b, path[i - 1] if i > 0 else a * 2.0 - b, path[i + 2] if i + 2 <= last else b * 2.0 - a, x - i)
	var r := (sizes[i] as Vector2).cubic_interpolate(sizes[i + 1], sizes[maxi(i - 1, 0)], sizes[mini(i + 2, last)], x - i)
	var n := (b - a).normalized().cross(Vector3.RIGHT)
	return c + Vector3.RIGHT * sin(u * TAU) * r.x + n * Figure.up_of(u) * r.y


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":  # A slow heavy hop, leaning forward, the tail up and clear of the ground.
			var k := fposmod(a.way / ABOUT.stride, 1.0)
			var up := Animal.arc(clampf(k / 0.7, 0.0, 1.0))
			a.slide("all", Vector3(0, 0.085 * up, 0))
			a.tilt("body", Vector3(0.34 - 0.13 * sin(k * TAU), 0, 0))
			a.tilt("head", Vector3(-0.28 + 0.10 * sin(k * TAU), 0, 0))
			for side: String in ["l", "r"]:
				a.tilt("leg_" + side, Vector3(0.55 * up, 0, 0))
				a.tilt("arm_" + side, Vector3(0.20 - 0.20 * up, 0, 0))
				a.tilt("fore_" + side, Vector3(0.35, 0, 0))
			a.curl("tail", Vector3(1.75 + 0.25 * up, 0, 0))
		"habit":  # A leaf in one hand, eaten slowly, while it looks at nothing much.
			a.breathe()
			var bite := smoothstep(0.35, 0.6, sin(t * 1.5 - 0.6)) * 0.35
			var chew := sin(a.clock * 17.0) * (1.0 - bite)
			a.tilt("arm_r", Vector3(-0.55, 0, 0))
			a.tilt("fore_r", Vector3(-0.62 + bite, -0.10, 0))
			a.tilt("head", Vector3(0.05 + 0.022 * chew, 0.10, 0.02 * chew))
			a.tilt("tail_1", Vector3(0, 0, 0.05 * sin(a.clock * 0.9)))
			a.show_part("leaf")
		"gentle":  # Leans down over the edge of the bough and turns its head to have a look at you.
			a.breathe()
			var k := Animal.during(t, 0.0, 3.6, 0.8)
			a.tilt("body", Vector3(0.52 * k, 0, 0))
			a.watch("head", 0.4 * k)
			a.tilt("head", Vector3(0.12 * k, 0, 0.75 * k * smoothstep(0.6, 1.4, t)))
			for side: String in ["l", "r"]:
				a.tilt("arm_" + side, Vector3(-0.30 * k, 0, 0))  # The hands reach down for the bough.
				a.tilt("fore_" + side, Vector3(0.75 * k, 0, 0))
				a.tilt("ear_" + side, Vector3(0, 0, 0.15 * k * a.chance(floorf(a.clock * 1.5))))
		"sleep":  # Folded forward with its nose on its chest.
			a.shut = true
			a.breathe("body", 0.03, 0.2)
			a.tilt("body", Vector3(0.16, 0, 0))
			a.tilt("head", Vector3(0.62, 0, 0.08))
			for side: String in ["l", "r"]:
				a.tilt("ear_" + side, Vector3(0.2, 0, -0.45 if side == "r" else 0.45))
		_:
			a.usual(what, t)
			a.tilt("tail_1", Vector3(0, 0, 0.05 * sin(a.clock * 0.7)))
			a.tilt("tail_2", Vector3(0, 0, 0.06 * sin(a.clock * 0.7 - 0.8)))
			for side: String in ["l", "r"]:
				a.tilt("ear_" + side, Vector3(0, 0.3 * a.chance(floorf(a.clock * 0.7) + (0.5 if side == "l" else 0.0)), 0))
