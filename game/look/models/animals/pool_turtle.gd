extends RefCounted
## Freshwater turtles, all of the kind that fold their necks away sideways under the edge of the shell. Low oval shells of
## thirteen big plates and a rim of small ones, webbed feet with claws, and a neck that is a bend. "swim" is at the surface, y = 0.
## Every shell is drawn from the same few numbers: `long` and `wide` are half its size, `high` its dome, `neck` and `head` lengths.

const KINDS := [
	{"id": "longneck", "name": "Eastern long-necked", "shell": "453f3b", "seam": "262223", "under": "ddd0ac", "skin": "57544f", "throat": "cfc3a6", "iris": "cfc4a0",
		"long": 0.104, "wide": 0.078, "high": 0.036, "neck": 0.122, "thick": 0.0150, "head": 0.046, "broad": 0.0185, "rump": 0.08, "saw": 0.0},
	{"id": "murray", "name": "Murray short-necked", "shell": "85805a", "seam": "57543c", "under": "e6dab6", "skin": "7d7d68", "throat": "d3cba9", "iris": "d0b968", "stripe": "f0e6c4",
		"long": 0.130, "wide": 0.098, "high": 0.052, "neck": 0.050, "thick": 0.0195, "head": 0.056, "broad": 0.0230, "rump": 0.10, "saw": 0.0},
	{"id": "saw", "name": "Saw-shelled", "shell": "6b543f", "seam": "3d2f25", "under": "cdb98d", "skin": "69645f", "throat": "cbb98f", "iris": "bfa468", "cap": "4d4744",
		"long": 0.126, "wide": 0.100, "high": 0.046, "neck": 0.050, "thick": 0.0210, "head": 0.062, "broad": 0.0275, "rump": 0.16, "saw": 0.12},
	{"id": "painted", "name": "Painted, red-bellied", "shell": "5b5a58", "seam": "39373b", "under": "cb5c4a", "skin": "66695c", "throat": "d0705c", "iris": "cfba72", "stripe": "f0dc8e", "rim": "c4513f", "brow": true,
		"long": 0.130, "wide": 0.094, "high": 0.050, "neck": 0.050, "thick": 0.0185, "head": 0.055, "broad": 0.0215, "rump": 0.08, "saw": 0.0},
]
const ABOUT := {"size": 0.38, "coat": "scale", "speed": 0.13, "stride": 0.12, "gait": "walk", "reach": 0.3}
const RIM := 0.050  ## How high the edge of the shell is.
const WATER := -0.068


## Where a place on the shell is, seen from above as a round: q is 0 in the middle and 1 at the rim, `turn` 0 at the front.
static func _on(k: Dictionary, x: float, z: float, up := 0.0) -> Vector3:
	var q := minf(Vector2(x, z).length(), 1.0)
	var turn := atan2(x, z)
	var saw := 0.0
	if k.saw > 0.0 and absf(turn) > 1.75:  # Teeth along the back edge, one to each small plate.
		saw = float(k.saw) * smoothstep(0.80, 1.0, q) * (0.5 - absf(fposmod(absf(turn) / PI * 12.0, 1.0) - 0.5)) * 2.0
	return Vector3(x * (1.0 + saw) * float(k.wide) * (1.0 - float(k.rump) * z), RIM + float(k.high) * (1.0 - pow(q, 2.3)) + up, z * (1.0 + saw) * float(k.long) + _middle(k))


## The shell sits back from the middle by as much as the neck reaches forward.
static func _middle(k: Dictionary) -> float:
	return -0.5 * (float(k.neck) + float(k.head) - 0.024)


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var shell := Color(k.shell)
	var seam := Color(k.seam)
	var under := Color(k.under)
	var skin := Color(k.skin)
	var throat := Color(k.throat)
	var rim := Color(k.get("rim", k.shell))
	var mid := _middle(k)
	var front: float = mid + float(k.long)
	var back: float = mid - float(k.long)
	var m := a.kit
	a.joint("body", Vector3(0, 0.045, mid))
	# The shell: a dark dome that shows between the plates, and a flat floor.
	m.surf(24, 4, func(u: float, v: float) -> Vector3:
		var q := sin(v * PI * 0.5)
		return _on(k, sin(u * TAU) * q, cos(u * TAU) * q, -0.0012), func(_u: float, v: float, _p: Vector3) -> Color: return seam.lerp(rim, 0.6 if v == 1.0 else 0.0), true)
	m.surf(24, 2, func(u: float, v: float) -> Vector3:
		var q := 1.0 - v
		var p := _on(k, sin(u * TAU) * q, cos(u * TAU) * q)
		return Vector3(p.x, RIM - 0.0012 - 0.030 * (1.0 - pow(q, 3.0)), p.z), func(_u: float, v: float, _p: Vector3) -> Color: return rim.lerp(under, 0.0 if v == 0.0 else 1.0), true)
	# Five plates down the middle, four each side.
	var at := [0.83, 0.53, 0.18, -0.19, -0.55, -0.83]
	for i in 5:
		var half := [0.23, 0.27, 0.27, 0.26, 0.20]
		_plate(a, k, Vector2(-half[i], at[i] - 0.014), Vector2(half[i], at[i] - 0.014), Vector2(half[i], at[i + 1] + 0.014), Vector2(-half[i], at[i + 1] + 0.014), shell.darkened(0.03 * (i % 2)), 4, 3)
	var turns := [0.42, 0.98, 1.60, 2.22, 2.76]
	var inner := [0.80, 0.37, 0.0, -0.37, -0.78]
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var a1: float = turns[i] + 0.020
			var a2: float = turns[i + 1] - 0.020
			_plate(a, k, Vector2(s * 0.31, minf(inner[i], 0.70) - 0.014), Vector2(s * 0.815 * sin(a1), 0.815 * cos(a1)), Vector2(s * 0.815 * sin(a2), 0.815 * cos(a2)), Vector2(s * 0.31, maxf(inner[i + 1], -0.70) + 0.014), shell.lightened(0.03 * (i % 2)), 3, 2)
	# And the small ones round the rim.
	for i in 24:
		var a1 := (i + 0.05) / 24.0 * TAU
		var a2 := (i + 0.95) / 24.0 * TAU
		m.surf(2, 1, func(u: float, v: float) -> Vector3:
			var turn := lerpf(a1, a2, u)
			var q := lerpf(0.855, 1.0, v)
			return _on(k, sin(turn) * q, cos(turn) * q, 0.0010), func(u: float, v: float, _p: Vector3) -> Color: return shell.darkened(0.06).lerp(rim, v if u != 0.5 or not k.has("rim") else v * 0.75), false, false)
	# A short tail.
	a.loft([Vector3(0, 0.040, back + 0.020), Vector3(0, 0.034, back - 0.010), Vector3(0.004, 0.026, back - 0.026)], [0.012, 0.008, 0.003], skin, 7, 5)
	# Neck and head. A stripe runs from the corner of the mouth back along the neck, in those that have one.
	var thick: float = k.thick
	var low := 0.042
	var root := front - 0.030
	var high := 0.058 if k.neck > 0.1 else 0.052
	var to: float = front + float(k.neck) - 0.012
	var neck := [Vector3(0, low, root), Vector3(0, lerpf(low, high, 0.35), lerpf(root, to, 0.34)), Vector3(0, lerpf(low, high, 0.75), lerpf(root, to, 0.67)), Vector3(0, high, to)]
	a.bend("neck", neck, "body")
	m.glow = Figure.FACE * 0.6
	a.loft(neck, [thick * 1.25, thick * 1.05, thick * 0.96, thick * 0.92], func(u: float, _v: float, p: Vector3) -> Color:
		return throat.lerp(skin, smoothstep(-0.55, -0.10, Figure.up_of(u))).darkened(0.05 * sin(p.z * 420.0)), 10, 10)
	if k.has("stripe"):
		for s: float in [-1.0, 1.0]:
			m.tube([Vector3(s * thick * 1.02, lerpf(low, high, 0.5) - 0.006, lerpf(root, to, 0.5)), Vector3(s * thick * 0.94, high - 0.007, to)], [0.0028, 0.0040], Color(k.stripe), 5, 3)
	a.joint("head", Vector3(0, high, to), "neck_3")
	m.glow = Figure.FACE
	var l: float = k.head
	var b: float = k.broad
	var cap := Color(k.get("cap", k.skin))
	a.loft([Vector3(0, high, to - 0.004), Vector3(0, high + 0.001, to + l * 0.32), Vector3(0, high, to + l * 0.64), Vector3(0, high - 0.001, to + l * 0.90)],
			[Vector2(b * 0.80, b * 0.66), Vector3(b, b * 0.70, b * 0.68), Vector3(b * 0.80, b * 0.60, b * 0.54), Vector3(b * 0.36, b * 0.32, b * 0.30)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				return throat.lerp(skin, smoothstep(-0.50, -0.15, up)).lerp(cap, smoothstep(0.35, 0.7, up) * smoothstep(0.75, 0.6, v)), 12, 9)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * b * 0.12, high + b * 0.10, to + l * 0.90 + b * 0.36), Vector3(b * 0.05, b * 0.05, b * 0.06), Figure.DARK, 4, 3)
		# The mouth, a long line that turns up a little at the back.
		m.tube([Vector3(0, high - b * 0.10, to + l * 0.90 + b * 0.38), Vector3(s * b * 0.44, high - b * 0.13, to + l * 0.86), Vector3(s * b * 0.86, high - b * 0.13, to + l * 0.60), Vector3(s * b * 0.99, high - b * 0.04, to + l * 0.40)], [0.0009, 0.0011, 0.0011, 0.0007], skin.darkened(0.5), 3, 4)
		if k.has("stripe"):  # Along the jaw, below the mouth.
			m.tube([Vector3(s * b * 0.42, high - b * 0.25, to + l * 0.84), Vector3(s * b * 0.80, high - b * 0.28, to + l * 0.58), Vector3(s * b * 0.965, high - b * 0.26, to + l * 0.30), Vector3(s * b * 0.80, high - b * 0.32, to - 0.002)], [0.0020, 0.0034, 0.0042, 0.0034], Color(k.stripe), 5, 5)
		if k.has("brow"):  # From the nose, through the eye and on behind it.
			m.tube([Vector3(s * b * 0.24, high + b * 0.18, to + l * 0.98), Vector3(s * b * 0.62, high + b * 0.35, to + l * 0.74), Vector3(s * b * 0.88, high + b * 0.34, to + l * 0.42), Vector3(s * b * 0.88, high + b * 0.26, to + l * 0.08)], [0.0014, 0.0022, 0.0030, 0.0018], Color(k.stripe), 5, 5)
	m.glow = 0.0
	a.eyes(Vector3(b * 0.67, high + b * 0.24, to + l * 0.64), 0.0056, Color(k.iris), Vector3(0.82, 0.24, 0.48), 0.72)
	# Legs out to the sides, with webbed feet. The hind ones are the paddles.
	for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		var s := -1.0 if leg.ends_with("l") else 1.0
		var fore := leg[4] == "f"
		var turn := 0.80 if fore else 2.42
		var edge := _on(k, sin(turn), cos(turn))
		var d := Vector3(s * 0.62, 0, 0.78) if fore else Vector3(s * 0.70, 0, -0.71)
		var hip := Vector3(s * edge.x * 0.68, 0.040, mid + (edge.z - mid) * 0.72)
		var knee := Vector3(s * (edge.x + 0.006), 0.034, edge.z)
		var foot := knee + Vector3(d.x * 0.010, -0.027, d.z * 0.010)
		var tint := skin.lerp(Color(k.rim), 0.30) if k.has("rim") else skin
		a.joint(leg, hip, "body")
		a.loft([hip, knee, foot], [0.017, 0.0145, 0.0115], tint, 7, 5, Vector3.BACK, 0.6)
		var across := Vector3(d.z, 0, -d.x)
		var out := 0.034 if fore else 0.042
		m.surf(9, 2, func(u: float, v: float) -> Vector3:  # A fan with a thin edge, its web dipping between the claws.
			var x := u * 2.0 - 1.0
			var r := out * v * (1.0 - 0.14 * absf(sin(u * PI * 4.0)))
			return foot + Vector3(0, 0.005 - 0.0095 * v, 0) - d * 0.006 + (d * cos(x * 0.78) + across * sin(x * 0.78)) * r, func(_u: float, v: float, _p: Vector3) -> Color: return tint.darkened(0.18 * v), false, false)
		for i in 4:
			var x := (i - 1.5) * 0.44
			var ray := d * cos(x) + across * sin(x)
			var tip := foot - d * 0.006 + ray * out * 0.80
			m.tube([Vector3(tip.x, 0.0040, tip.z), Vector3(tip.x, 0.0015, tip.z) + ray * 0.014], [0.0028, 0.0008], seam.darkened(0.2), 3, 1)


## One plate of the shell, laid a hair above it. The corners go round it, on the round that the shell is seen from above.
static func _plate(a: Animal, k: Dictionary, p1: Vector2, p2: Vector2, p3: Vector2, p4: Vector2, color: Color, nu: int, nv: int) -> void:
	a.kit.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var p := p1.lerp(p2, u).lerp(p4.lerp(p3, u), v)
		return _on(k, p.x, p.y, 0.0016), func(u: float, v: float, _p: Vector3) -> Color: return color.darkened(0.16 if u in [0.0, 1.0] or v in [0.0, 1.0] else 0.0), false, false)


static func act(a: Animal, what: String, t: float) -> void:
	var much := 1.0 if a.kind == 0 else 0.55  # The long neck has more to say.
	match what:
		"go", "run":
			var k := a.way / ABOUT.stride
			_steps(a, k)
			var side := sin(k * TAU)
			a.tilt("body", Vector3(0.015 * sin(k * TAU * 2.0), 0.05 * side, 0.045 * side))
			a.slide("body", Vector3(0, 0.004, 0))
			a.curl("neck", Vector3(0.02, -0.16 * side * much, 0))
			a.tilt("head", Vector3(0, -0.05 * side, 0))
		"swim":  # At the surface, shell awash and nose up. Corner by corner, unhurried.
			a.slide("all", Vector3(0, WATER + 0.003 * sin(a.clock * 1.9), 0))
			a.tilt("body", Vector3(-0.10, 0.03 * sin(a.clock * 4.4), 0.03 * sin(a.clock * 2.2)))
			a.curl("neck", Vector3(-0.34, 0.16 * much * sin(a.clock * 1.1), 0))
			a.tilt("head", Vector3(0.30, 0, 0))
			for leg: String in Animal.TROT:
				var s := -1.0 if leg.ends_with("l") else 1.0
				var beat := a.clock * 4.4 + float(Animal.TROT[leg]) * TAU
				var fore := leg[4] == "f"
				a.tilt(leg, Vector3(0, -s * (0.55 * sin(beat) + (0.10 if fore else -0.25)), s * 0.22 * cos(beat)))
		"habit":  # Basks: neck out as far as it goes, hind legs stretched behind with the feet spread to the sun.
			a.breathe("body", 0.010, 0.2)
			var k := smoothstep(0.0, 1.6, t)
			a.tilt("body", Vector3(-0.07 * k, 0, 0))
			a.curl("neck", Vector3(-0.36 * k, 0.22 * much * sin(t * 0.5) * k, 0))
			a.tilt("head", Vector3(0.18 * k, 0.10 * sin(t * 0.5), 0))
			a.slide("neck_1", Vector3(0, 0, 0.010 * k))
			for s: float in [-1.0, 1.0]:
				var stretch := smoothstep(0.0, 1.0, k + 0.10 * sin(t * 1.3 + s))
				a.tilt("leg_bl" if s < 0 else "leg_br", Vector3(0, s * 0.62 * stretch, s * 0.30 * stretch))
				a.slide("leg_bl" if s < 0 else "leg_br", Vector3(0, 0.004, -0.012) * stretch)
		"gentle":  # Draws in, thinks, and puts its head out again to one side. It stays out.
			a.breathe("body", 0.012, 0.4)
			var fold := Animal.during(t, 0.0, 2.4, 0.7)
			var peep := Animal.during(t, 1.8, 3.9, 0.7)
			_fold(a, fold)
			a.curl("neck", Vector3(-0.12, 0.55 * much, 0) * peep * (1.0 - fold))
			a.tilt("head", Vector3(-0.08, 0.25, 0.12) * peep)
		"sleep":
			a.shut = true
			a.breathe("body", 0.015, 0.2)
			_fold(a, 1.0)
		"wary":
			_fold(a, 0.55)
			a.watch("head", 0.3, 0.6)
		_:
			a.breathe("body", 0.012, 0.35)
			var beat := a.clock / 3.4
			var n := floorf(beat)
			var turn := lerpf(a.chance(n), a.chance(n + 1.0), smoothstep(0.0, 0.3, beat - n))
			var lift := lerpf(a.chance(n + 0.5), a.chance(n + 1.5), smoothstep(0.0, 0.3, beat - n))
			a.curl("neck", Vector3(-0.10 + 0.10 * lift, 0.75 * turn * much, 0))
			a.tilt("head", Vector3(0.08 - 0.08 * lift, 0.18 * turn, 0))
			a.watch("head", 0.35 * a.ease_, 0.5)


## Neck laid sideways along the front of the shell, under its edge, and feet drawn in.
static func _fold(a: Animal, k: float) -> void:
	var long := a.kind == 0
	a.slide("body", Vector3(0, -0.016 * k, 0))
	a.slide("neck_1", Vector3(-0.030 if long else -0.012, 0.002, -0.010 if long else -0.030) * k)
	a.tilt("neck_1", Vector3(0.05, 1.05 if long else 0.70, 0) * k)
	a.tilt("neck_2", Vector3(0.05, 0.55, 0) * k)
	a.tilt("neck_3", Vector3(0, 0.40 if long else 0.25, 0) * k)
	a.tilt("head", Vector3(0, 0.25, 0) * k)
	for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		var s := -1.0 if leg.ends_with("l") else 1.0
		a.slide(leg, Vector3(-s * 0.020, 0.016, -0.016 if leg[4] == "f" else 0.014) * k)


## Feet that swing round level with the ground, one at a time. `k` counts strides.
static func _steps(a: Animal, k: float) -> void:
	for leg: String in Animal.FOUR:
		var s := -1.0 if leg.ends_with("l") else 1.0
		var at := fposmod(k + float(Animal.FOUR[leg]), 1.0)
		var down := at < 0.66
		var reach := lerpf(1.0, -1.0, at / 0.66) if down else lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, (at - 0.66) / 0.34))
		var up := 0.0 if down else sin((at - 0.66) / 0.34 * PI)
		a.tilt(leg, Vector3(0, -s * 0.42 * reach, s * 0.30 * up))
