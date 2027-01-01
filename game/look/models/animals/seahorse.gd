extends RefCounted
## A seahorse: upright, in bony rings, with a horse's bowed head, a small crown, and a tail wound round a stalk of sea grass.

const KINDS := [
	{"id": "whites", "name": "White's", "coat": "93795a", "ring": "5c4836", "front": "c8b08a", "saddle": "ddccaa", "crown": 1.0, "belly": 1.0, "spines": 0.35, "eye": "cdb27a"},
	{"id": "big_belly", "name": "Big-belly", "whole": 1.25, "coat": "d3c5a6", "ring": "b3a07c", "front": "ece2c8", "saddle": "d8bd6a", "crown": 0.45, "belly": 1.38, "spines": 0.0, "eye": "d9c27a"},
	{"id": "yellow", "name": "Yellow", "coat": "d0b460", "ring": "a78848", "front": "e6d69c", "saddle": "ebdca4", "crown": 1.0, "belly": 1.0, "spines": 0.35, "eye": "e6d3a0"},
	{"id": "spiny", "name": "Spiny", "coat": "dccba6", "ring": "c0a273", "front": "ece3cc", "saddle": "94704e", "crown": 1.5, "belly": 0.86, "spines": 1.0, "eye": "d8b878"},
	{"id": "red", "name": "Deep red", "coat": "763f40", "ring": "4c2a32", "front": "a06a60", "saddle": "b98274", "crown": 1.35, "belly": 0.88, "spines": 0.75, "eye": "d8b98a"},
]
const ABOUT := {"size": 0.24, "speed": 0.10, "gait": "swim", "swims": true, "hidden": ["grass"], "reach": 0.25}
const STALK := 0.041  ## How far in front of it the stalk stands.


## A body in bony rings, squared off: like Figure.loft, with a ridge at every ring. `sizes` are side, front and back.
static func _ringed(a: Animal, path: Array, sizes: Array, rings: int, nu: int, color: Callable) -> void:
	var m := path.size() - 1
	var rows := rings * 2
	var along := func(t: float, list: Array) -> Vector3:
		var x := clampf(t, 0.0, 1.0) * m
		var i := mini(int(x), m - 1)
		var p: Vector3 = list[i]
		var q: Vector3 = list[i + 1]
		return p.cubic_interpolate(q, list[i - 1] if i > 0 else p * 2.0 - q, list[i + 2] if i + 2 <= m else q * 2.0 - p, x - i)
	a.kit.surf(nu, rows + 2, func(u: float, v: float) -> Vector3:
		var row := roundi(v * (rows + 2))
		var t := clampf((row - 1.0) / rows, 0.0, 1.0)
		var c: Vector3 = along.call(t, path)
		var d: Vector3 = (along.call(t + 0.012, path) - along.call(t - 0.012, path)).normalized()
		var r: Vector3 = along.call(t, sizes)
		var ridge := 1.045 if row % 2 == 0 else 0.945
		var k := 0.03 if row == 0 or row == rows + 2 else ridge * (1.0 - 0.055 * cos(u * TAU * 4.0))
		var side := Vector3.RIGHT if absf(d.y) > 0.45 else Vector3.UP  # Where the tail winds round, it goes level.
		var s := (side - d * side.dot(d)).normalized()
		var up := Figure.up_of(u)
		return c + (s * sin(u * TAU) * r.x + d.cross(s) * up * (r.y if up > 0.0 else r.z)) * k, color, true)


## A thorn, or one point of the crown.
static func _thorn(a: Animal, at: Vector3, out: Vector3, long: float, wide: float, color: Color, tip: Color) -> void:
	var d := out.normalized()
	var s := d.cross(Vector3(0.3, 0.2, 0.9)).normalized()
	var o := s.cross(d)
	a.kit.surf(4, 1, func(u: float, v: float) -> Vector3:
		return at + d * long * v + (s * cos(u * TAU) + o * sin(u * TAU)) * wide * (1.0 - v * 0.96), func(_u: float, v: float, _p: Vector3) -> Color: return color.lerp(tip, v), true)


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var coat := Color(k.coat)
	var ring := Color(k.ring)
	var front := Color(k.front)
	var saddle := Color(k.saddle)
	var belly: float = k.belly
	var spines: float = k.spines
	var thorn := Color("2e2226") if spines > 0.6 else front
	var m := a.kit
	# Trunk: a thin neck, a deep chest, and in again to the tail. It is drawn from the top down, so "up" is its front.
	a.joint("body", Vector3(0, 0.010, 0))
	var trunk := [Vector3(0, 0.092, -0.008), Vector3(0, 0.070, -0.013), Vector3(0, 0.046, -0.007), Vector3(0, 0.020, 0.000), Vector3(0, -0.008, 0.000), Vector3(0, -0.034, -0.007)]
	var girth := [Vector3(0.0115, 0.012, 0.012), Vector3(0.0125, 0.0125, 0.012), Vector3(0.0165, 0.0175, 0.0140), Vector3(0.0195 * lerpf(1.0, belly, 0.4), 0.0245 * belly, 0.0165), Vector3(0.0175 * lerpf(1.0, belly, 0.5), 0.0220 * belly, 0.0150), Vector3(0.0088, 0.0088, 0.0088)]
	_ringed(a, trunk, girth, 11, 12, func(u: float, v: float, p: Vector3) -> Color:
		var up := Figure.up_of(u)
		var c := coat.lerp(ring, 0.75 if roundi(v * 24.0) % 2 == 1 else 0.0)
		if k.id != "big_belly":  # Pale or dark saddles over the back.
			c = c.lerp(saddle, 0.85 * maxf(smoothstep(0.016, 0.008, absf(p.y - 0.062)), smoothstep(0.016, 0.008, absf(p.y - 0.004))) * smoothstep(0.2, -0.4, up))
		return c.lerp(front, smoothstep(0.35, 0.95, up) * 0.85))
	# Head, bowed a little, with a long thin snout that widens at the mouth.
	a.joint("head", Vector3(0, 0.090, -0.008), "body")
	m.glow = Figure.FACE
	var long := 1.0 if k.id != "big_belly" else 0.90
	a.loft([Vector3(0, 0.097, -0.010), Vector3(0, 0.095, 0.009), Vector3(0, 0.084, 0.027), Vector3(0, 0.0755, 0.027 + 0.019 * long), Vector3(0, 0.068, 0.027 + 0.036 * long)],
			[Vector2(0.0135, 0.0145), Vector3(0.0155, 0.0160, 0.0205), Vector3(0.0098, 0.0098, 0.0128), Vector2(0.0054, 0.0056), Vector2(0.0062, 0.0072)],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := coat.lerp(front, 0.6 * smoothstep(0.1, -0.7, up)).lerp(ring, 0.35 * smoothstep(0.5, 1.0, up))
				if spines > 0.6 or k.id == "whites":  # Fine bars across the snout.
					c = c.lerp(Color("efe4cc") if spines > 0.6 else ring, 0.75 * smoothstep(0.3, 0.8, sin(p.z * 480.0)) * smoothstep(0.030, 0.038, p.z))
				return c.darkened(0.15 * smoothstep(0.96, 1.0, v)), 10, 11)
	# The crown: five points on a short stand.
	var tall: float = k.crown
	a.loft([Vector3(0, 0.106, -0.004), Vector3(0, 0.111 + 0.007 * tall, -0.007)], [Vector2(0.0070, 0.0075), Vector2(0.0050, 0.0055)], coat.lerp(front, 0.3), 6, 2)
	for i in 5:
		var way := i * TAU / 5.0
		var o := Vector3(sin(way), 0, cos(way))
		_thorn(a, Vector3(0, 0.110 + 0.007 * tall, -0.007) + o * 0.0035, o * 0.7 + Vector3.UP, 0.004 + 0.007 * tall, 0.0032, coat.lerp(front, 0.3), thorn)
	for s: float in [-1.0, 1.0]:  # One over each eye, and one at the cheek.
		_thorn(a, Vector3(s * 0.0105, 0.1065, 0.012), Vector3(0.6 * s, 1, 0.1), 0.005 + 0.008 * spines, 0.0030, coat, thorn)
		_thorn(a, Vector3(s * 0.0128, 0.082, 0.004), Vector3(s, -0.5, 0), 0.004 + 0.006 * spines, 0.0030, coat, thorn)
	a.eyes(Vector3(0.0135, 0.0980, 0.0130), 0.0076, Color(k.eye), Vector3(0.88, 0.10, 0.44), 0.62)
	m.glow = 0.0
	# Two little fins where a horse's ears would be, and the one on its back that does the work.
	var clear := front.lerp(coat, 0.35)
	for s: float in [-1.0, 1.0]:
		a.joint("fin_l" if s < 0 else "fin_r", Vector3(s * 0.011, 0.086, -0.012), "head")
		a.sheet(4, 2, func(u: float, v: float) -> Vector3:
			var fan := lerpf(-0.75, 0.75, u)
			return Vector3(s * (0.0095 + 0.007 * v), 0.086 + sin(fan) * lerpf(0.003, 0.0135, v), -0.011 - cos(fan) * 0.0135 * v), clear)
	a.joint("fin_back", Vector3(0, 0.008, -0.013), "body")
	a.sheet(6, 3, func(u: float, v: float) -> Vector3:
		var fan := lerpf(-0.80, 0.80, u)
		return Vector3(0.0012 * sin(u * 19.0) * v, 0.006 + sin(fan) * lerpf(0.012, 0.030, v), -0.011 - 0.027 * v * (0.55 + 0.45 * cos(fan * 1.3)) + 0.004 * absf(u - 0.5)), func(u: float, v: float, _p: Vector3) -> Color: return clear.lerp(ring, 0.6 * smoothstep(0.55, 0.75, v) * smoothstep(1.0, 0.9, v) + 0.25 * (roundi(u * 6.0) % 2)))
	# Spots on the big-bellied one.
	if k.id == "big_belly":
		a.on("body")
		for spot: Array in [[0.066, 0.25, 0.0034], [0.046, -0.15, 0.0040], [0.038, 0.55, 0.0032], [0.022, 0.05, 0.0044], [0.013, 0.62, 0.0036], [-0.004, -0.10, 0.0038], [0.030, -0.60, 0.0034]]:
			for s: float in [-1.0, 1.0]:
				_spot(a, trunk, girth, spot[0], spot[1] * PI * 0.5, s, spot[2], Color("4a3a36"))
		a.on("head")
		for at: Vector3 in [Vector3(0.0120, 0.0855, 0.0125), Vector3(0.0128, 0.0905, -0.006), Vector3(0.0075, 0.1100, 0.004)]:
			for s: float in [-1.0, 1.0]:
				m.ball(at * Vector3(s, 1, 1), 0.0032, Color("4a3a36"), 5, 3)
	# Thorns down the ridges of the trunk.
	if spines > 0.0:
		a.on("body")
		for i in 6:
			var t := (i + 1.0) / 6.6 * 5.0
			var n := mini(int(t), 4)
			var c: Vector3 = (trunk[n] as Vector3).lerp(trunk[n + 1], t - n)
			var g: Vector3 = (girth[n] as Vector3).lerp(girth[n + 1], t - n)
			for s: float in [-1.0, 1.0]:
				_thorn(a, c + Vector3(s * g.x * 0.62, 0, -g.z * 0.62), Vector3(s * 0.8, 0.15, -0.9), 0.004 + 0.008 * spines, 0.0030, coat, thorn)
				_thorn(a, c + Vector3(s * g.x * 0.74, 0, g.y * 0.55), Vector3(s, 0.1, 0.55), 0.003 + 0.006 * spines, 0.0028, coat, thorn)
	# The tail goes down, forward, and once and a bit round the stalk.
	var r := 0.0115
	var tail := [Vector3(0, -0.022, -0.0050), Vector3(0, -0.050, -0.0085), Vector3(0, -0.072, 0.0010), Vector3(0, -0.087, 0.0160)]
	for i in 6:
		var way := i * TAU * 0.225
		tail.append(Vector3(sin(way) * r, -0.0935 - i * 0.0052, STALK - cos(way) * r))
	a.bend("tail", [tail[0], tail[1], tail[2], tail[4], tail[6] + Vector3(0, 0, 0.001), tail[9]], "body")
	var thick := []
	for i in tail.size():
		var w := lerpf(0.0112, 0.0030, pow(i / 9.0, 0.80))
		thick.append(Vector3(w, w, w))
	_ringed(a, tail, thick, 17, 8, func(_u: float, v: float, _p: Vector3) -> Color:
		var c := coat.lerp(ring, 0.75 if roundi(v * 36.0) % 2 == 1 else 0.0)
		return c.lerp(saddle, 0.85 * smoothstep(0.2, 0.7, sin(v * 32.0))))
	if spines > 0.6:
		for i in 3:
			for s: float in [-1.0, 1.0]:
				_thorn(a, (tail[i] as Vector3).lerp(tail[i + 1], 0.6) + Vector3(s * 0.0055, 0, -0.004), Vector3(s, 0.2, -0.8), 0.008 * spines, 0.0026, coat, thorn)
	# The stalk it holds, with two blades of its own.
	a.joint("grass", Vector3(0, -0.125, STALK))
	var green := func(_u: float, v: float, _p: Vector3) -> Color: return Color("8a9a62").lerp(Color("b4bd80"), v)
	m.tube([Vector3(0, -0.134, STALK), Vector3(0, -0.095, STALK), Vector3(0.001, -0.050, STALK + 0.002)], [0.0046, 0.0044, 0.0034], Color("909c68"), 6, 4)
	for each: Array in [[Vector3(-0.010, 0.020, 0.012), 0.0060], [Vector3(0.016, -0.004, 0.020), 0.0052], [Vector3(0.012, 0.034, 0.024), 0.0045]]:
		var to: Vector3 = each[0]
		a.sheet(2, 7, func(u: float, v: float) -> Vector3:
			var bow := v * v
			return Vector3(to.x * bow * 1.6 + (u - 0.5) * 2.0 * (each[1] as float) * sin(PI * clampf(0.16 + v * 0.80, 0.0, 1.0)), lerpf(-0.070, to.y, v), STALK + to.z * bow + 0.0014 * cos((u - 0.5) * PI)), green)


## A round mark lying on the trunk: how high, how far round from the side towards the front, and on which side.
static func _spot(a: Animal, trunk: Array, girth: Array, y: float, way: float, s: float, size: float, color: Color) -> void:
	for i in trunk.size() - 1:
		if y <= trunk[i].y and y >= trunk[i + 1].y:
			var f: float = (trunk[i].y - y) / (trunk[i].y - trunk[i + 1].y)
			var c: Vector3 = (trunk[i] as Vector3).lerp(trunk[i + 1], f)
			var g: Vector3 = (girth[i] as Vector3).lerp(girth[i + 1], f)
			var out := Vector3(cos(way) * g.x * s, 0, sin(way) * (g.y if way > 0.0 else g.z))
			a.kit.xf = Transform3D(Basis.looking_at(-out.normalized()), c + out * 0.99)
			a.kit.ball(Vector3.ZERO, Vector3(size, size, 0.0012), color, 7, 4)
			a.kit.xf = Transform3D.IDENTITY


## The fins are never still: small, and very quick.
static func _fins(a: Animal, hard: float) -> void:
	a.tilt("fin_back", Vector3(0, (0.16 + 0.20 * hard) * sin(a.clock * 38.0), 0))
	for s: float in [-1.0, 1.0]:
		a.tilt("fin_l" if s < 0 else "fin_r", Vector3(0, s * (0.15 + (0.12 + 0.16 * hard) * sin(a.clock * 33.0 + s)), 0))


## Unwinds the tail from the stalk: 0 holds on and 1 has let go.
static func _loose(a: Animal, k: float) -> void:
	a.tilt("tail_5", Vector3(0.0, -2.3 * k, 0.0))
	a.tilt("tail_4", Vector3(0.25 * k, -0.75 * k, 0))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("whole", 1.0)))  # How big it is beside the other kinds.
	match what:
		"swim", "go", "run", "fly":  # Upright and in no hurry, the tail hooked in front.
			var hard := clampf(a.pace / float(ABOUT.speed), 0.0, 1.0)
			_fins(a, 0.4 + 0.6 * hard)
			a.slide("all", Vector3(0, 0.010 * sin(a.clock * 1.1), 0))
			a.tilt("all", Vector3(0.10 + 0.14 * hard, 0, 0.05 * sin(a.clock * 0.8)))
			a.tilt("head", Vector3(-0.08 - 0.08 * hard, 0.10 * sin(a.clock * 0.6), 0))
			a.curl("tail", Vector3(0.10 * sin(a.clock * 0.9), 0.12 * sin(a.clock * 0.7), 0))
			a.tilt("tail_2", Vector3(0.35, 0, 0))
			a.tilt("tail_4", Vector3(-0.35, 0, 0))
		"habit":  # Lets go, drifts a little way, thinks better of it and takes hold again.
			a.show_part("grass")
			var part := fposmod(t, 8.0)
			var off := smoothstep(0.4, 1.4, part) * smoothstep(7.2, 6.0, part)
			var away := smoothstep(1.1, 3.2, part) * smoothstep(6.3, 4.4, part)
			_fins(a, 0.3 + 0.7 * away)
			_loose(a, off)
			a.slide("body", Vector3(0.050 * away, 0.024 * away + 0.004 * sin(a.clock * 1.3) * off, -0.040 * away))
			a.tilt("body", Vector3(-0.10 * away + 0.03 * sin(a.clock * 0.9), 0.55 * away, -0.16 * away))
			a.tilt("tail_2", Vector3(0.25 * away, 0, 0))
			a.tilt("head", Vector3(0.10 * away, -0.25 * away, 0))
		"gentle":  # Bows, and turns side-on, as a pair do when they meet in the morning.
			a.show_part("grass")
			var k := Animal.during(t, 0.0, 3.6, 0.7)
			var bow := smoothstep(0.2, 0.9, t) * smoothstep(2.0, 1.4, t) + 0.7 * smoothstep(2.1, 2.6, t) * smoothstep(3.6, 3.0, t)
			_fins(a, 0.5)
			a.tilt("head", Vector3(0.38 * bow, 0.10 * k, 0))
			a.tilt("body", Vector3(0.06 * bow, 0.75 * k, 0))
			a.tilt("tail_1", Vector3(0, -0.25 * k, 0))
			a.tilt("tail_2", Vector3(0, -0.25 * k, 0))
			a.tilt("tail_3", Vector3(0, -0.25 * k, 0))
		"sleep":
			a.shut = true
			a.show_part("grass")
			_fins(a, 0.0)
			a.tilt("head", Vector3(0.30, 0, 0.05))
			a.tilt("body", Vector3(0.03 + 0.02 * sin(a.clock * 0.6), 0, 0.03 * sin(a.clock * 0.5)))
		_:  # Holds on and sways with the water.
			a.show_part("grass")
			_fins(a, 0.1)
			var sway := sin(a.clock * 0.9)
			a.tilt("body", Vector3(0.03 * sin(a.clock * 0.7), 0.05 * sway, 0.04 * sway))
			a.tilt("tail_2", Vector3(0, 0, -0.03 * sway))
			a.glance("head", 0.22, 3.2, 0.10)
			a.watch("head", (0.8 if what == "wary" else 0.5 * a.ease_), 0.6)
