extends RefCounted
## A satin bowerbird: a stout, round-headed bird the size of a small pigeon, with a violet eye and a liking for anything blue.
## The regent bowerbird, black and gold, is its near relation.

const KINDS := [
	{"id": "satin_male", "name": "Satin, male", "back": "1f2239", "sheen": "343f74", "belly": "1c1d32", "wing": "1e2036", "tail": "1c1e34", "head": "212542", "bill": "bfc9b4", "eye": "7a5fd0", "leg": "a3a07c", "thing": "cap"},
	{"id": "green", "name": "Satin, female", "back": "66704e", "sheen": "7b8560", "belly": "dcd9b4", "wing": "75614e", "tail": "7a624c", "head": "6c7558", "bill": "5b5348", "eye": "4b74cf", "leg": "9a9474", "thing": "feather"},
	{"id": "changing", "name": "Satin, changing", "back": "66704e", "sheen": "7b8560", "belly": "d6d4b0", "wing": "726050", "tail": "75614e", "head": "6c7558", "bill": "a9ae92", "eye": "6466cc", "leg": "a09a78", "thing": "cap"},
	{"id": "regent", "name": "Regent, male", "back": "25212a", "sheen": "38343f", "belly": "211d26", "wing": "25212a", "tail": "221e27", "head": "dfb040", "bill": "dcae52", "eye": "ecd06a", "leg": "4a4442", "thing": "leaf"},
]
const GOLD := Color("dda934")
const INK := Color("20243f")
const ABOUT := {"size": 0.32, "coat": "feather", "speed": 1.1, "gait": "skip", "stride": 0.17, "leap": 0.035, "flap": {"rate": 5.5, "high": 0.75, "low": 0.55, "glide": 0.3}, "perch": true, "tucks": true, "hidden": ["treasure", "gift"],
	"face": {"yaw": 0.74, "top": -0.06, "nod": -0.05}}
const GIFT := Vector3(0, 0.006, 0.150)  ## Where it puts the blue thing down.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var m := a.kit
	var back := Color(k.back)
	var sheen := Color(k.sheen)
	var belly := Color(k.belly)
	var wing := Color(k.wing)
	var head := Color(k.head)
	var scaled: bool = kind == 1 or kind == 2
	# Blue-black feathers coming in among the green, on the one that is half way.
	var patch := func(c: Color, p: Vector3) -> Color:
		if kind != 2:
			return c
		var n := sin(p.x * 61.0 + p.y * 74.0 + 0.6) + sin(p.z * 83.0 - p.y * 52.0 + p.x * 30.0) + 0.6 * sin(p.y * 118.0 + p.z * 47.0)
		return c.lerp(INK, smoothstep(0.10, 0.38, n))
	a.joint("body", Vector3(0, 0.075, -0.005))
	var skin := m.points.size()
	a.loft([Vector3(0, 0.084, -0.066), Vector3(0, 0.094, -0.022), Vector3(0, 0.115, 0.022), Vector3(0, 0.156, 0.050)],
			[Vector2(0.022, 0.020), Vector2(0.045, 0.044), Vector2(0.049, 0.048), Vector2(0.0355, 0.036)], func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var top := back.lerp(sheen, 0.5 * smoothstep(0.3, 0.9, up))
				if kind == 3:
					return belly.lerp(top, smoothstep(-0.2, 0.4, up)).lerp(GOLD, smoothstep(0.62, 0.72, v) * smoothstep(-0.05, 0.25, up))
				var under := belly
				if scaled:  # Each pale feather has a dark edge, which makes a pattern of scales.
					under = belly.darkened(0.04)
				return patch.call(under.lerp(top, smoothstep(0.0, 0.30, up)), p), 18, 10)
	if scaled:
		for row in 4:
			for i in 7:
				var u := (i - 3) * 0.066 + (0.033 if row % 2 else 0.0)
				if absf(u) < 0.215 and (kind == 1 or (i + row) % 3):
					_scallop(m, skin, fposmod(u, 1.0), 5.6 + row * 1.85, Color("756b46"))
	# Head: round and smooth, with feathers coming down over the root of a stout bill.
	a.joint("head", Vector3(0, 0.152, 0.048), "body")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.160, 0.024), Vector3(0, 0.180, 0.060), Vector3(0, 0.174, 0.090), Vector3(0, 0.171, 0.104)],
			[Vector2(0.028, 0.028), Vector3(0.0360, 0.032, 0.035), Vector3(0.025, 0.020, 0.021), Vector3(0.015, 0.012, 0.012)], func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				if kind == 3:  # A gold hood, reddest over the bill, above a black face and throat.
					var line := lerpf(-0.35, 0.55, smoothstep(0.35, 0.75, v))
					return belly.lerp(head.lerp(Color("d47a30"), 0.6 * smoothstep(0.55, 0.85, v)), smoothstep(line - 0.12, line + 0.12, up))
				var c := head.lerp(sheen, 0.6 * smoothstep(0.4, 1.0, up))
				if scaled:
					c = c.lerp(belly.darkened(0.25), 0.75 * smoothstep(-0.35, -0.85, up))
				return patch.call(c, p), 14, 8)
	var bill := Color(k.bill)
	a.loft([Vector3(0, 0.176, 0.098), Vector3(0, 0.175, 0.122), Vector3(0, 0.167, 0.142)], [Vector3(0.0125, 0.0105, 0.003), Vector3(0.0095, 0.0080, 0.002), Vector3(0.003, 0.0035, 0.001)], bill, 8, 4)
	a.joint("jaw", Vector3(0, 0.170, 0.092), "head")
	a.loft([Vector3(0, 0.1725, 0.097), Vector3(0, 0.1720, 0.119), Vector3(0, 0.1662, 0.137)], [Vector3(0.0118, 0.002, 0.0075), Vector3(0.0085, 0.0015, 0.0055), Vector3(0.0025, 0.001, 0.002)], bill.darkened(0.10), 7, 3)
	m.glow = 0.0
	a.on("head")
	Face.eyes(a, Vector3(0.0238, 0.1845, 0.0755), 0.0132, {"lid": head.lerp(sheen, 0.5).lightened(0.08), "iris": Color(k.eye), "yaw": ABOUT.face.yaw, "pupil": 0.52})
	# Wings.
	var feathers := func(along: float, across: float, p: Vector3) -> Color:
		var c := wing.lerp(back, smoothstep(0.30, 0.10, along)).darkened(0.12 * smoothstep(0.1, 0.9, sin(across * 25.0)))
		if kind == 3:
			return c.lerp(GOLD, smoothstep(0.24, 0.34, along) * smoothstep(0.86, 0.76, along) * smoothstep(0.02, 0.12, across))
		if kind == 0:
			return c.lerp(sheen, 0.45 * smoothstep(0.5, 0.9, sin(across * 13.0 + along * 5.0)))
		return patch.call(c, p)
	for s: float in [-1.0, 1.0]:
		Plumage.folded(a, s, [Vector3(0.038, 0.136, 0.034), Vector3(0.0485, 0.108, 0.000), Vector3(0.036, 0.089, -0.050), Vector3(0.017, 0.080, -0.098)],
				[Vector2(0.008, 0.017), Vector2(0.010, 0.032), Vector2(0.010, 0.023), Vector2(0.004, 0.007)], func(u: float, v: float, p: Vector3) -> Color: return feathers.call(v, 0.1 + 0.9 * (1.0 - absf(u * 2.0 - 1.0)), p), 9, 8)
		Plumage.spread(a, s, Vector3(0.032, 0.132, 0.008), 0.190, 0.105, func(along: float, across: float, p: Vector3) -> Color: return feathers.call(lerpf(0.05, 1.0, along), across, p), 0.35, 0.12, 0, 11, 4)
		Plumage.leg(a, s, Vector3(0.021, 0.076, -0.008), Vector3(0.025, 0, 0.004), 0.0056, 0.030, Color(k.leg), 0.017, belly.lerp(back, 0.5) if kind != 0 else belly)
	Plumage.tail(a, Vector3(0, 0.086, -0.062), Vector3(0, 0.066, -0.166), 0.032, 0.058, func(x: float, _y: float, p: Vector3) -> Color:
		return patch.call(Color(k.tail).darkened(0.12 * smoothstep(0.0, 0.8, sin(x * 25.0))), p), 0.12, 6, 5)
	# Something blue: one in its bill, and the same one set down on the ground.
	var hold := Vector3(0, 0.167, 0.143)
	a.joint("treasure", hold, "head")
	_treasure(a, k.thing, hold, true)
	a.joint("gift", GIFT, "all")
	_treasure(a, k.thing, GIFT, false)


## The dark edge of one pale feather: a thin crescent on the breast, which was drawn just before from point `from`, 18 points
## round. `row` counts along it, and the open side looks at the head.
static func _scallop(m: MeshKit, from: int, u: float, row: float, color: Color) -> void:
	var at := func(x: float, y: float) -> Vector3:
		var along := clampf(y, 0.0, 15.99)
		var i := int(fposmod(x, 1.0) * 18.0)
		var k := from + int(along) * 19 + i
		var across := fposmod(x, 1.0) * 18.0 - i
		return m.points[k].lerp(m.points[k + 1], across).lerp(m.points[k + 19].lerp(m.points[k + 20], across), along - int(along))
	var k0 := from + int(row) * 19 + int(u * 18.0)
	var out := (m.normals[k0] + m.normals[k0 + 1] + m.normals[k0 + 19] + m.normals[k0 + 20]).normalized()
	m.surf(4, 2, func(x: float, v: float) -> Vector3:  # Raised along its middle, which also tells surf which way is out.
		var side := x * 2.0 - 1.0
		var deep := 0.62 * side * side + v * 0.40 * (1.0 - side * side)
		return (at.call(u + side * 0.029, row + deep) as Vector3) + out * (0.0008 + 0.0022 * sin(v * PI)), color)


## A bottle top, a parrot's blue feather, or a green leaf: regents set out leaves, seeds and shells.
static func _treasure(a: Animal, thing: String, at: Vector3, held: bool) -> void:
	var blue := Color("3a6fc4") if thing != "leaf" else Color("7f9a3e")
	var vein := Color("28304f") if thing != "leaf" else Color("55692c")
	if thing == "cap":
		var round_ := [Vector2(0.0, 0.0055), Vector2(0.0135, 0.0055), Vector2(0.0160, 0.0030), Vector2(0.0165, -0.0055), Vector2(0.0135, -0.0055), Vector2(0.0125, 0.0020), Vector2(0.0, 0.0022)]
		var turn_ := Basis.from_euler(Vector3(1.25, 0, 0)) if held else Basis.IDENTITY
		var off := Vector3(0, -0.006, 0.010) if held else Vector3.ZERO
		a.kit.surf(12, 6, func(u: float, v: float) -> Vector3:
			var p: Vector2 = round_[roundi(v * 6.0)]
			return at + off + turn_ * Vector3(cos(u * TAU) * p.x, p.y, sin(u * TAU) * p.x), func(u: float, v: float, _p: Vector3) -> Color: return blue.lightened(0.10 * float(roundi(u * 12.0) % 2) * float(v > 0.3 and v < 0.6)).darkened(0.35 * smoothstep(0.6, 0.8, v)), true)
	else:
		a.sheet(4, 7, func(u: float, v: float) -> Vector3:
			var x := (v - (0.22 if held else 0.5)) * 0.074
			var w := (u - 0.5) * 0.021 * sqrt(maxf(sin(clampf(v * 0.93 + 0.05, 0.0, 1.0) * PI), 0.01))
			var hump := 0.0035 * (1.0 - pow(u * 2.0 - 1.0, 2.0)) + 0.012 * v * v
			return at + (Vector3(x, hump - 0.002, w) if held else Vector3(x, hump, w)), func(u: float, v: float, _p: Vector3) -> Color:
				return blue.lerp(vein, 0.75 * smoothstep(0.3, 0.05, absf(u - 0.5)) if v > 0.85 or absf(u - 0.5) < 0.1 else 0.0).lightened(0.12 * u))


## Wings half open and swept back, k from 0 to 1.
static func _half_open(a: Animal, k: float, lift: float, quiver: float) -> void:
	a.open_wings(k)
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		a.tilt("wing_" + side, Vector3(0.10, s * lerpf(1.25, 0.62, k), s * (lift + quiver)))
		a.tilt("tip_" + side, Vector3(0, s * lerpf(0.9, 0.55, k), s * quiver * 1.4))


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"habit":  # Holds out its blue thing, hops, and buzzes with its wings half open. The green one only turns it about and looks.
			a.show_part("treasure")
			var c := fposmod(t, 3.2)
			var show_ := Animal.during(c, 0.5, 2.5, 0.22)
			var buzz := sin(a.clock * 62.0)
			if a.kind == 1:
				a.open_wings(0.0)
				a.breathe()
				a.tilt("head", Vector3(0.12, 0.55 * a.chance(floorf(t / 1.1)), 0.35 * a.chance(floorf(t / 1.1) + 0.5)) * smoothstep(0.0, 0.2, fposmod(t, 1.1)) * smoothstep(1.1, 0.95, fposmod(t, 1.1)))
				var hop := Animal.arc(clampf((c - 2.6) / 0.3, 0.0, 1.0))
				a.slide("all", Vector3(0, 0.03 * hop, 0))
				return
			_half_open(a, show_, 0.30, 0.10 * buzz * show_)
			a.tilt("body", Vector3(0.20 * show_ + 0.012 * buzz * show_, 0, 0))
			a.tilt("head", Vector3(-0.30 * show_, 0.0, 0.22 * show_ * sin(t * 2.1)))
			a.tilt("tail", Vector3(0.55 * show_, 0, 0))
			var beat := fposmod(c, 0.40) / 0.40
			var hop := Animal.arc(beat) * float(c > 0.8 and c < 2.4)
			a.slide("all", Vector3(0, 0.030 * hop, 0))
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.45 * hop, 0, 0))
			a.tilt("all", Vector3(0, 0.45 * sin(t * 1.96), 0))
		"gentle":  # Bends down, puts the blue thing in front of you, steps back and looks up to see if you like it.
			a.open_wings(0.0)
			var down := Animal.during(t, 0.5, 1.9, 0.5)
			var after := Animal.during(t, 1.9, 3.8, 0.4)
			a.tilt("body", Vector3(0.68 * down - 0.10 * after, 0, 0))
			a.tilt("head", Vector3(0.45 * down, 0, 0.36 * after * (1.0 if t < 2.8 else -1.0) * smoothstep(0.0, 0.18, absf(t - 2.8))))
			a.watch("head", 0.7 * after)
			a.tilt("tail", Vector3(0.25 * down, 0, 0))
			a.tilt("jaw", Vector3(0.25 * Animal.during(t, 1.2, 1.7, 0.12), 0, 0))
			a.slide("all", Vector3(0, 0.022 * Animal.arc(clampf((t - 2.0) / 0.28, 0.0, 1.0)), 0))
			if t < 1.35:
				a.show_part("treasure", smoothstep(0.0, 0.2, t))
			else:
				a.show_part("gift", smoothstep(4.0, 3.7, t))
		_:
			a.usual(what, t)
