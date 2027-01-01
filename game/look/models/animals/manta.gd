extends RefCounted
## A manta ray: a wide flat body with long pointed wings, a broad mouth right at the front, and a soft paddle either side of it.

const Ray := preload("res://look/models/animals/ray.gd")
const KINDS := [
	{"id": "reef", "name": "Reef manta", "back": "2c2e38", "patch": "f1ede3", "belly": "f4efe4", "spot": "35343b", "rim": "77767a"},
	{"id": "pale", "name": "Pale-backed", "back": "777b82", "patch": "f6f2e8", "belly": "f4efe4", "spot": "55545a", "rim": "a3a2a1"},
	{"id": "oceanic", "name": "Oceanic manta", "whole": 1.22, "back": "22232b", "patch": "f0ece2", "belly": "f1ece0", "spot": "2b2a30", "rim": "3a3a42"},
	{"id": "black", "name": "Black manta", "back": "1f2028", "patch": "30313a", "belly": "2b2b33", "spot": "ece7dc", "rim": "1f2028"},
]
const ABOUT := {"size": 2.6, "coat": "wet_skin", "speed": 0.8, "gait": "swim", "swims": true, "reach": 1.3}

const OUTLINE := [Vector2(0, 0.500), Vector2(0.150, 0.500), Vector2(0.265, 0.435), Vector2(0.430, 0.330), Vector2(0.700, 0.255), Vector2(1.000, 0.090), Vector2(1.290, -0.270),
		Vector2(1.040, -0.165), Vector2(0.760, -0.150), Vector2(0.480, -0.275), Vector2(0.240, -0.430), Vector2(0.100, -0.500), Vector2(0, -0.505)]


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var id: String = k.id
	var back := Color(k.back)
	var patch := Color(k.patch)
	var belly := Color(k.belly)
	var spot := Color(k.spot)
	var rim := Color(k.rim)
	var m := a.kit
	var d: Ray.Disc = Ray.Disc.new(OUTLINE, 42)
	d.top = 0.155
	d.low = 0.105
	d.ridge = 0.34
	d.wing = 0.17
	d.flat = 3.4
	a.joint("body", Vector3.ZERO)
	var rows := {}
	for s: float in [-1.0, 1.0]:  # Each wing bends in three places.
		var up := "body"
		var path := []
		var row := PackedInt32Array([a.names["body"]])
		for i in 4:
			path.append(Vector3([0.24, 0.52, 0.86, 1.30][i] * s, 0, 0))
			if i < 3:
				var each := "wing_%s_%d" % ["l" if s < 0.0 else "r", i + 1]
				a.joint(each, path[i], up)
				row.append(a.names[each])
				up = each
		rows[s] = [path, row]
	a._from_here(func(p: Vector3) -> PackedVector2Array:
		var side: Array = rows[1.0 if p.x > 0.0 else -1.0]
		return Figure._along(Vector3(p.x, 0, 0), side[0], side[1]))
	d.draw(m, 12, func(p: Vector3, r: float, below: bool) -> Color:
		var x := absf(p.x)
		if below:
			var c := belly.lerp(rim, 0.85 * smoothstep(0.80, 0.98, r) * smoothstep(0.42, 0.20, p.z + x * 0.25) * smoothstep(0.15, 0.45, x))
			if id == "black":  # A white blaze down the middle of an otherwise dark belly.
				return c.lerp(Color("e9e4d9"), smoothstep(0.17, 0.09, x) * smoothstep(-0.36, -0.22, p.z) * smoothstep(0.30, 0.18, p.z))
			return c.lerp(back, smoothstep(0.93, 1.0, r) * smoothstep(0.35, 0.6, x))
		return back.lerp(patch, 0.35 * smoothstep(0.88, 1.0, x / 1.30) if id != "black" else 0.0))
	# The marks over the shoulders. Each ends softly behind, except the oceanic's, which is cut square.
	for s: float in [-1.0, 1.0]:
		match id:
			"oceanic":  # Two white blocks with a straight front edge, and the black between them makes a T.
				d.patch(m, _side(s, [Vector2(0.075, 0.285), Vector2(0.23, 0.280), Vector2(0.42, 0.235), Vector2(0.60, 0.150)]), _side(s, [Vector2(0.085, 0.040), Vector2(0.17, 0.085), Vector2(0.34, 0.125), Vector2(0.60, 0.135)]), patch, 10, 5, 0.012)
			"reef", "pale":  # A hook that starts beside the head and fades back down the shoulder: the dark between is a Y.
				d.patch(m, _side(s, [Vector2(0.150, 0.360), Vector2(0.30, 0.315), Vector2(0.46, 0.235), Vector2(0.62, 0.120)]), _side(s, [Vector2(0.050, -0.090), Vector2(0.17, -0.050), Vector2(0.36, -0.010), Vector2(0.62, 0.050)]),
						func(u: float, v: float, _p: Vector3) -> Color: return patch.lerp(back, clampf(smoothstep(0.42, 1.0, v) + smoothstep(0.72, 1.0, u), 0.0, 1.0)), 10, 5, 0.013)
	# Belly: spots between the gills on a reef manta, and only below them on an oceanic.
	var spots := [Vector2(-0.02, -0.10), Vector2(0.07, -0.06), Vector2(-0.09, -0.16), Vector2(0.05, -0.19), Vector2(0.15, -0.14), Vector2(-0.17, -0.11), Vector2(-0.03, -0.25), Vector2(0.11, -0.27), Vector2(-0.13, -0.25)]
	if id in ["reef", "pale"]:
		spots.append_array([Vector2(0.03, 0.04), Vector2(-0.05, 0.09), Vector2(0.06, 0.13), Vector2(-0.02, 0.19), Vector2(0.27, -0.10), Vector2(-0.30, -0.14), Vector2(0.36, -0.03)])
	elif id == "oceanic":
		spots.append_array([Vector2(0.22, -0.20), Vector2(-0.23, -0.19)])
	else:
		spots = []
	for i in spots.size():
		d.dot(m, spots[i].x, spots[i].y, 0.016 + 0.017 * Ray.some(i + 2.0), spot, true, 1.0, 7, 0.009)
	for s: float in [-1.0, 1.0]:
		for i in 5:  # Gills.
			var x := 0.200 - 0.016 * i
			var z := 0.215 - 0.062 * i
			d.patch(m, _side(s, [Vector2(x - 0.075, z + 0.012), Vector2(x, z + 0.016), Vector2(x + 0.055, z - 0.004)]), _side(s, [Vector2(x - 0.075, z + 0.006), Vector2(x, z - 0.003), Vector2(x + 0.055, z - 0.010)]), Color("6d6a6c") if id != "black" else Color("121218"), 4, 1, 0.004, true)
	a.on("body")
	# The front of the head: a wide slot of a mouth, dark inside, with a pale lip under it.
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.022, 0.300), Vector3(0, 0.014, 0.440), Vector3(0, 0.006, 0.515), Vector3(0, 0.002, 0.548)], [Vector3(0.230, 0.090, 0.080), Vector3(0.232, 0.066, 0.066), Vector3(0.224, 0.050, 0.054), Vector3(0.214, 0.042, 0.046)],
			func(u: float, v: float, _p: Vector3) -> Color: return belly.lerp(back, smoothstep(-0.25, 0.10, Figure.up_of(u))) if v < 0.93 else Color("17161d"), 18, 7, Vector3.RIGHT, 0.16)
	m.glow = 0.0
	# The soft paddles, one each side of the mouth, dark outside and pale within.
	for s: float in [-1.0, 1.0]:
		a.joint("lobe_l" if s < 0.0 else "lobe_r", Vector3(0.225 * s, 0, 0.47), "body")
		a.loft([Vector3(0.222 * s, 0.004, 0.370), Vector3(0.244 * s, -0.002, 0.500), Vector3(0.232 * s, -0.018, 0.610), Vector3(0.196 * s, -0.036, 0.705)], [Vector2(0.050, 0.062), Vector2(0.050, 0.066), Vector2(0.048, 0.056), Vector2(0.040, 0.036)],
				func(u: float, _v: float, _p: Vector3) -> Color: return back.lerp(belly if id != "black" else Color("8f8d8c"), smoothstep(0.25, 0.75, -s * sin(u * TAU))), 10, 6)
	a.eyes(Vector3(0.281, 0.024, 0.425), 0.035, Color("8f8778"), Vector3(0.92, 0.12, 0.38), 0.72, "body")
	# A small fin at the root of a short thin tail, and the hip fins.
	a.loft([Vector3(0, 0.050, -0.415), Vector3(0, 0.105, -0.470), Vector3(0, 0.125, -0.530)], [Vector2(0.014, 0.060), Vector2(0.010, 0.040), Vector2(0.003, 0.014)], back, 6, 3)
	for s: float in [-1.0, 1.0]:
		a.loft([Vector3(0.090 * s, 0, -0.420), Vector3(0.120 * s, -0.004, -0.510), Vector3(0.115 * s, -0.006, -0.570)], [Vector2(0.055, 0.018), Vector2(0.046, 0.012), Vector2(0.022, 0.006)], func(u: float, _v: float, _p: Vector3) -> Color: return belly.lerp(back, smoothstep(-0.3, 0.1, Figure.up_of(u))), 8, 3, Vector3.LEFT)
	var tail := [Vector3(0, 0.010, -0.42), Vector3(0, 0.010, -0.72), Vector3(0, 0.004, -1.02), Vector3(0, 0, -1.32)]
	a.bend("tail", tail, "body")
	a.loft(tail, [Vector2(0.040, 0.034), Vector2(0.016, 0.016), Vector2(0.010, 0.010), Vector2(0.004, 0.004)], back, 7, 9)


static func _side(s: float, line: Array) -> Array:
	return line.map(func(p: Vector2) -> Vector2: return Vector2(p.x * s, p.y))


## Slow beats that run out along the wing: the root leads and the tip follows. `glide` 1 holds them out still.
static func beat(a: Animal, much: float, rate: float, glide := 0.0) -> void:
	var t := a.clock * TAU * rate
	for side: String in ["l", "r"]:
		var s := -1.0 if side == "l" else 1.0
		for i in 3:
			var lift: float = much * [0.62, 0.72, 0.85][i] * sin(t - i * 0.75) + 0.05
			var held: float = [0.10, 0.02, -0.14][i]
			a.tilt("wing_%s_%d" % [side, i + 1], Vector3(-0.06 * much * cos(t - i * 0.75) * (1.0 - glide), 0, s * lerpf(lift, held, glide)))
	a.slide("body", Vector3(0, -0.085 * much * sin(t - 0.3) * (1.0 - glide), 0))
	a.ripple("tail", 0.05, 0.22, 0.7)
	for side: String in ["l", "r"]:
		var s := -1.0 if side == "l" else 1.0
		a.tilt("lobe_" + side, Vector3(0.05 * sin(a.clock * 0.9), -0.10 * s + 0.05 * s * sin(a.clock * 0.7), 0))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("whole", 1.0)))  # How big it is beside the other kinds.
	match what:
		"habit":  # A slow roll right over, white belly to the light and round again, with the mouth lobes spread to feed.
			var k := smoothstep(0.4, 4.6, t)
			beat(a, 0.34, 0.30, 0.55 * sin(k * PI))
			a.tilt("body", Vector3(-0.22 * sin(k * PI), 0, 0))
			a.tilt("all", Vector3(0, 0, TAU * k))
			for s: float in [-1.0, 1.0]:
				a.tilt("lobe_l" if s < 0.0 else "lobe_r", Vector3(0.25, 0.22 * s, 0) * sin(k * PI))
		"gentle":  # Turns, passes close, and tips one wing with its eye on you.
			var k := Animal.during(t, 0.0, 3.6, 0.8)
			beat(a, 0.30, 0.30, 0.85 * k)
			a.tilt("body", Vector3(0, 0.30 * k, -0.42 * k))
			a.tilt("wing_l_2", Vector3(0, 0, -0.16 * k))
			a.tilt("wing_l_3", Vector3(0, 0, (-0.20 - 0.12 * sin(t * 3.4)) * k))
		"sleep":  # Never quite stops. It glides with its eyes half shut and beats now and then.
			a.shut = true
			beat(a, 0.12, 0.13, 0.5)
		"wary":
			beat(a, 0.18, 0.4, 0.6)
		"go", "run":
			beat(a, 0.62 if what == "go" else 0.74, 0.38 if what == "go" else 0.62)
			a.tilt("body", Vector3(clampf(-a.climb * 0.35, -0.35, 0.35), 0, 0))
		_:  # A few beats, then a glide.
			var glide := Animal.during(fposmod(a.clock * 0.11, 1.0), 0.55, 0.95, 0.10)
			beat(a, 0.46, 0.32, glide)
			a.tilt("body", Vector3(clampf(-a.climb * 0.35, -0.35, 0.35), 0, 0.04 * sin(a.clock * 0.4)))
