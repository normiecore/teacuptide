extends RefCounted
## A gull: a full white breast, a round head on a short neck, and folded wings that end in black, spotted with white. The silver
## gull is small and neat with a fine red bill. The two black-backed ones are big, and the Pacific gull's bill is enormous.

const KINDS := [
	{"id": "silver", "name": "Silver", "big": 0.84, "mantle": "a4a7ab", "quill": "2a2930", "bill": "9d5247", "tip": "8a4139", "legs": "a15a4e", "eye": "f1ead8", "ring": "a05548", "deep": 1.0, "long": 1.0, "spots": 3},
	{"id": "young_silver", "name": "Young silver", "big": 0.83, "mantle": "a9a59e", "quill": "38322f", "bill": "4a3d3a", "tip": "2c2628", "legs": "86685a", "eye": "", "ring": "", "deep": 0.96, "long": 0.96, "spots": 0},
	{"id": "pacific", "name": "Pacific", "big": 1.18, "mantle": "35333a", "quill": "26242b", "bill": "cda646", "tip": "b04030", "legs": "c9a352", "eye": "f1ead8", "ring": "c79a48", "deep": 1.95, "long": 1.22, "spots": 0},
	{"id": "kelp", "name": "Kelp", "big": 1.10, "mantle": "3c3b42", "quill": "28262d", "bill": "cfae52", "tip": "cfae52", "legs": "a5a07c", "eye": "efe6cc", "ring": "b8623c", "deep": 1.36, "long": 1.10, "spots": 3},
]
const ABOUT := {"size": 0.52, "coat": "feather", "speed": 0.65, "gait": "strut", "stride": 0.17, "bob": 0.0, "flap": {"rate": 2.3, "high": 0.62, "low": 0.42, "glide": 0.55, "rhythm": 0.22}, "hidden": ["cap", "cap_down"], "perch": true, "reach": 0.75,
	"face": {"yaw": 0.78, "top": -0.14, "slant": -0.16}}
const WHITE := Color("f4efe4")
const SPECK := Color("75614f")
const CAP := Vector3(0, 0.0055, 0.200)  ## Where it puts the bottle top down.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var id: String = k.id
	var g: float = k.big
	var young := id == "young_silver"
	var large := id in ["pacific", "kelp"]
	var stout := 1.09 if id == "pacific" else (1.05 if large else 1.0)
	var mantle := Color(k.mantle)
	var quill := Color(k.quill)
	var bill := Color(k.bill)
	var tip := Color(k.tip)
	var m := a.kit
	m.glow = -2.51  # Without the clay specks, which look like dirt on white.
	var nape := Vector3(0, 0.250, 0.098) * g
	a.joint("body", Vector3(0, 0.135, -0.012) * g)
	a.joint("neck", Vector3(0, 0.196, 0.066) * g, "body")
	a.joint("head", nape, "neck")
	a._from_here(Figure._along.bind([Vector3(0, 0.150, -0.140) * g, Vector3(0, 0.196, 0.066) * g, nape], PackedInt32Array([a.names["body"], a.names["body"], a.names["neck"]])))
	a.loft([Vector3(0, 0.151, -0.165) * g, Vector3(0, 0.147, -0.085) * g, Vector3(0, 0.155, 0.002) * g, Vector3(0, 0.186, 0.062) * g, Vector3(0, 0.224, 0.090) * g, Vector3(0, 0.258, 0.100) * g],
			[Vector2(0.020, 0.017) * g, Vector2(0.050, 0.043) * g * stout, Vector2(0.064, 0.060) * g * stout, Vector2(0.053, 0.055) * g * stout, Vector2(0.038, 0.040) * g * stout, Vector2(0.0325, 0.0330) * g * stout],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := WHITE.lerp(mantle, smoothstep(0.10, 0.35, up) * smoothstep(0.69, 0.62, v) * smoothstep(0.10, 0.18, v))
				if young:
					var fleck := smoothstep(0.1, 0.7, sin(p.x / g * 190.0) * sin(p.z / g * 150.0))
					c = c.lerp(SPECK, 0.8 * fleck * smoothstep(0.2, 0.5, up) * smoothstep(0.70, 0.60, v) * smoothstep(0.10, 0.18, v))
				return c, 12, 15)
	a.on("head")
	m.glow = Figure.FACE
	var low_brow := 0.93 if id == "pacific" else 1.0
	a.loft([Vector3(0, 0.260, 0.088) * g, Vector3(0, 0.271, 0.110) * g, Vector3(0, 0.263, 0.147) * g],
			[Vector2(0.0322, 0.0322) * g * stout, Vector3(0.0365, 0.0365 * low_brow, 0.0340) * g * stout, Vector3(0.0165, 0.0165, 0.0155) * g * stout * (1.18 if id == "pacific" else 1.0)],
			func(_u: float, _v: float, p: Vector3) -> Color:
				if not young:
					return WHITE
				var q := (p / g - Vector3(0, 0.271, 0.110)) / 0.036  # A brown smudge behind the eye.
				return WHITE.lerp(SPECK, 0.60 * smoothstep(0.42, 0.10, Vector2(q.y - 0.05, (q.z + 0.45) * 0.8).length())), 14, 8, Vector3.RIGHT, 0.6)
	# Bill: straight, then hooked over at the end, with a bulge below just before it. On the Pacific gull it is as deep as a thumb, and deepest near the tip.
	var d: float = k.deep
	var l: float = k.long
	var shade := func(under: bool) -> Callable: return func(_u: float, v: float, _p: Vector3) -> Color:
		if id == "kelp":  # Red on the lower half only.
			return bill.lerp(Color("b03f30"), (1.0 if under else 0.0) * smoothstep(0.42, 0.52, v) * smoothstep(0.86, 0.76, v))
		return bill.lerp(tip, smoothstep(0.50, 0.60, v))
	var along := [Vector3(0, 0.2620, 0.148) * g, Vector3(0, 0.2612, 0.148 + 0.026 * l) * g, Vector3(0, 0.2592, 0.148 + 0.044 * l) * g, Vector3(0, 0.2545 - 0.0030 * (d - 1.0), 0.148 + 0.060 * l) * g]
	var wide := [0.0088 * sqrt(d) * g, 0.0064 * sqrt(d) * g, 0.0056 * sqrt(d) * g, 0.0018 * sqrt(d) * g]
	var above: Array = [0.0088 * d * g, 0.0082 * d * g, 0.0084 * d * g, 0.0026 * d * g] if id == "pacific" else [0.0098 * d * g, 0.0074 * d * g, 0.0064 * d * g, 0.0024 * d * g]
	a.loft(along, range(4).map(func(i: int) -> Vector3: return Vector3(wide[i], above[i], 0.0016 * g)), shade.call(false), 8, 6)
	a.joint("jaw", Vector3(0, 0.2600, 0.136) * g, "head")
	along[3] = Vector3(0, 0.2550 - 0.0030 * (d - 1.0), 0.148 + 0.053 * l) * g
	a.loft(along, range(4).map(func(i: int) -> Vector3: return Vector3(wide[i] * 0.92, 0.0010 * g, ([0.0088, 0.0082, 0.0094, 0.0022] if id == "pacific" else [0.0098, 0.0074, 0.0072, 0.0018])[i] * d * g)), shade.call(true), 7, 6)
	a.on("head")
	var eye := Vector3((0.0268 if id != "pacific" else 0.0280) * stout, 0.2775, 0.1235) * g
	Face.eyes(a, Vector3(eye.x * 0.86, eye.y + 0.0005 * g, eye.z + 0.0005 * g), 0.0124 * g * (0.94 if large else 1.0), {"lid": Color(k.ring).lerp(WHITE, 0.25) if k.ring != "" else SPECK.lerp(WHITE, 0.4),
			"iris": Color(k.eye) if k.eye != "" else Color("5d4836"), "yaw": ABOUT.face.yaw, "pupil": 0.55})
	# A bottle top: once in the bill, once on the sand.
	m.glow = 0.0
	a.joint("cap", Vector3(0, 0.250, 0.148 + 0.052 * l) * g, "head")
	_cap(a, Transform3D(Basis(Vector3.RIGHT, -1.36), Vector3(0, 0.2505 - 0.003 * d, 0.148 + 0.063 * l) * g))
	a.joint("cap_down", CAP * g, "all")
	_cap(a, Transform3D(Basis.IDENTITY, CAP * g))
	m.glow = -2.51
	for s: float in [-1.0, 1.0]:
		Plumage.folded(a, s, [Vector3(0.046 * stout, 0.190, 0.054) * g, Vector3(0.0590 * (stout * 2.0 - 1.0) , 0.168, 0.000) * g, Vector3(0.0480, 0.157, -0.090) * g, Vector3(0.0230, 0.156, -0.180) * g, Vector3(0.0050, 0.160, -0.282) * g],
				[Vector2(0.012, 0.022) * g, Vector2(0.0165, 0.0410) * g, Vector2(0.0135, 0.0320) * g, Vector2(0.0085, 0.0150) * g, Vector2(0.0018, 0.0028) * g], func(u: float, v: float, p: Vector3) -> Color:
					var low := 1.0 - absf(u - 0.5) * 2.0  # The path runs backwards, so u is 0 along the upper edge.
					var c := mantle.lightened(0.05 * smoothstep(0.3, 0.9, sin(v * 26.0 + low * 3.0)))
					if young:
						c = c.lerp(SPECK, 0.85 * smoothstep(-0.05, 0.45, sin(v * 58.0 + 1.0) * cos(u * TAU * 2.5 + floorf(v * 9.2) * PI * 0.5)))
					var edge := smoothstep(0.80, 0.92, low) * smoothstep(0.24, 0.32, v) * smoothstep(0.60, 0.52, v)
					c = c.lerp(WHITE, maxf(edge, 0.75 * smoothstep(0.54, 0.57, v) * smoothstep(0.625, 0.595, v)) if not young else 0.4 * edge)
					return c.lerp(quill, smoothstep(0.605, 0.645, v)), 10 if young else 8, 15 if young else 12)
		for j in mini(int(k.spots), 2):  # White tips to the long black feathers.
			m.ball(Vector3((0.0205 - 0.0065 * j) * s, 0.1660 + 0.0006 * j, -0.205 - 0.032 * j) * g, Vector3(0.0040, 0.0038, 0.0066) * g, WHITE, 5, 3)
		Plumage.spread(a, s, Vector3(0.044, 0.186, 0.030) * g, 0.460 * g, 0.128 * g, func(along: float, across: float, p: Vector3) -> Color:
			var c := mantle
			if young:
				c = c.lerp(SPECK, 0.7 * smoothstep(0.0, 0.6, sin(along * 40.0) * cos(across * 11.0)))
			var trail := smoothstep(0.76, 0.94, across) * smoothstep(0.80, 0.62, along)
			c = c.lerp(quill if young else WHITE, trail)
			if not large:  # A white blaze along the front of the outer wing.
				c = c.lerp(WHITE, smoothstep(0.45, 0.58, along) * smoothstep(0.62, 0.30, across) * smoothstep(0.86, 0.76, along))
			var black := smoothstep(0.76, 0.84, along + 0.10 * across) if not large else smoothstep(0.55, 0.85, along)
			c = c.lerp(quill, black)
			return c.lerp(WHITE, 0.95 * smoothstep(0.035, 0.02, absf(along - 0.93)) * smoothstep(0.75, 0.4, across) if int(k.spots) > 0 else 0.0), 0.85, 0.62, 0, 13, 4)
		Plumage.leg(a, s, Vector3(0.026, 0.118, -0.010) * g, Vector3(0.028, 0, 0.004) * g, 0.0066 * g * stout, 0.043 * g, Color(k.legs), 0.018 * g, WHITE, true)
		m.tube([Vector3(0.028 * s, 0.0052, 0.004) * g, Vector3(0.028 * s, 0.0036, 0.049) * g], [0.0056 * g, 0.0030 * g], Color(k.legs), 4, 1)  # The middle toe, for the web to hang from.
	Plumage.tail(a, Vector3(0, 0.153, -0.128) * g, Vector3(0, 0.146, -0.236) * g, 0.050 * g, 0.082 * g, func(_x: float, y: float, _p: Vector3) -> Color:
		if id == "pacific":  # The black band that no kelp gull has.
			return WHITE.lerp(quill, smoothstep(0.55, 0.64, y) * smoothstep(1.0, 0.90, y))
		return WHITE.lerp(SPECK, 0.7 * smoothstep(0.66, 0.76, y) * smoothstep(1.0, 0.9, y)) if young else WHITE, 0.15, 5, 6)


## A crimped blue bottle top.
static func _cap(a: Animal, at: Transform3D) -> void:
	var blue := Color("3f78a0")
	a.kit.surf(10, 5, func(u: float, v: float) -> Vector3:
		var r: float = [0.0004, 0.0125, 0.0150, 0.0172, 0.0150, 0.0004][roundi(v * 5.0)]
		var y: float = [0.0045, 0.0045, 0.0030, -0.0050, -0.0050, -0.0040][roundi(v * 5.0)]
		if roundi(v * 5.0) == 3:
			r += 0.0012 * (1.0 if roundi(u * 10.0) % 2 == 0 else -1.0)
		return at * Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("e9e2cf") if v < 0.1 else (blue if v < 0.7 else blue.darkened(0.3)), true)


static func bow(a: Animal, body: float, neck: float, head: float, k := 1.0) -> void:
	a.tilt("body", Vector3(body * k, 0, 0))
	a.tilt("neck", Vector3(neck * k, 0, 0))
	a.tilt("head", Vector3(head * k, 0, 0))


## Bill to the sand. The feet stay where they are.
static func reach(a: Animal, k: float) -> void:
	bow(a, 0.62, 0.72, 0.02 if a.kind < 2 else -0.02, k)
	a.slide("neck", Vector3(0, 0.016, 0.012) * k)


static func act(a: Animal, what: String, t: float) -> void:
	var g: float = KINDS[a.kind].big
	match what:
		"go", "run":
			a.usual(what, t)
			bow(a, 0.03, 0.10, -0.12)
			a.glance("head", 0.35, 1.9)
		"habit":  # Patters on the wet sand, watching between its feet. Stops, stares, and picks up what comes.
			a.open_wings(0.0)
			var u := fposmod(t, 6.0)
			var beat := Animal.during(u, 0.4, 3.6, 0.2)
			for leg: String in ["leg_l", "leg_r"]:
				var turn := sin(u * TAU * 3.4 + (0.0 if leg == "leg_l" else PI))
				a.slide(leg, Vector3(0, 0.020 * g * maxf(0.0, turn) * beat, 0))
				a.tilt(leg, Vector3(-0.10 * maxf(0.0, turn) * beat, 0, 0))
			a.slide("body", Vector3(0, 0.003 * g * sin(u * TAU * 6.8) * beat, 0))
			a.tilt("body", Vector3(0, 0.05 * sin(u * 1.9) * beat, 0.03 * sin(u * TAU * 3.4) * beat))
			var look := Animal.during(u, 0.0, 4.3, 0.45)
			var peck := Animal.during(u, 3.95, 4.55, 0.17) + 0.96 * Animal.during(u, 4.65, 5.15, 0.16)
			bow(a, 0.16, 0.52, 0.95, look * (1.0 - peck))
			reach(a, peck)
			a.tilt("head", Vector3(0, 0, 0.30 * a.chance(floorf(u * 1.6)) * look * (1.0 - peck)))
		"gentle":  # Picks up a bottle top, puts it down in front of you, stands back and looks at it with one eye and then the other.
			a.open_wings(0.0)
			var down := Animal.during(t, 0.55, 1.45, 0.35)
			reach(a, down)
			bow(a, -0.10, -0.14, 0.22, Animal.during(t, 0.0, 0.8, 0.3))
			if t < 1.12:
				a.show_part("cap", smoothstep(0.0, 0.2, t))
			else:
				a.show_part("cap_down", smoothstep(4.0, 3.75, t))
			var look := Animal.during(t, 1.45, 3.8, 0.35)
			bow(a, 0.10, 0.22, 0.42, look)
			var side := lerpf(1.0, -1.0, smoothstep(2.45, 2.65, t))
			a.tilt("head", Vector3(-0.10, 0.62 * side, -0.20 * side) * look)
		"sleep":  # Down on the sand, bill along its back.
			a.open_wings(0.0)
			a.shut = true
			a.breathe("body", 0.025, 0.22)
			a.slide("body", Vector3(0, -0.075 * g, 0))
			for leg: String in ["leg_l", "leg_r"]:
				a.swell(leg, Vector3(0.7, 0.15, 0.6))
				a.slide(leg, Vector3(0, -0.095 * g, 0))
			bow(a, 0.0, -0.35, 0.30)
			a.slide("neck", Vector3(0, -0.030, -0.010) * g)
			a.tilt("head", Vector3(0, 2.75, 0))
			a.slide("head", Vector3(0, -0.018, -0.014) * g)
		"fly":
			a.usual(what, t)
			bow(a, 0.04, 0.62, -0.62)
			a.glance("head", 0.30, 2.2, 0.15)
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.18, 0, 0))
				a.slide(leg, Vector3(0, 0.012, -0.020))
		"wary":
			a.usual(what, t)
			bow(a, -0.10, -0.14, 0.22)
		_:
			a.usual(what, t)
