extends RefCounted
## A tern: slim and low on very short legs, with a dagger of a bill, a black cap, and long pointed wings that cross over a
## forked tail. The noddy is a tern turned inside out: dark all over, with a white crown and a wedge of a tail.

const KINDS := [
	{"id": "crested", "name": "Crested", "big": 0.96, "mantle": "a3a5a8", "quill": "71767e", "bill": "c9ad52", "tip": "d0b866", "legs": "2a272a"},
	{"id": "fairy", "name": "Fairy", "big": 0.58, "mantle": "ccd0d3", "quill": "9ea4aa", "bill": "cf944a", "tip": "cf9c54", "legs": "c08a50"},
	{"id": "noddy", "name": "White-capped noddy", "big": 0.80, "mantle": "3c3638", "quill": "2c282b", "bill": "2a272a", "tip": "2a272a", "legs": "3b302d"},
	{"id": "caspian", "name": "Caspian", "big": 1.14, "mantle": "b3b7bb", "quill": "6d727a", "bill": "b9503e", "tip": "3a2a2b", "legs": "2a272a"},
]
const ABOUT := {"size": 0.36, "coat": "feather", "speed": 0.35, "gait": "strut", "stride": 0.075, "bob": 0.0, "flap": {"rate": 2.3, "high": 0.75, "low": 0.62, "glide": 0.10}, "hidden": ["fish"], "perch": true, "reach": 0.6}
const WHITE := Color("f4efe4")
const BLACK := Color("26232a")


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var id: String = k.id
	var g: float = k.big
	var noddy := id == "noddy"
	var mantle := Color(k.mantle)
	var quill := Color(k.quill)
	var under := mantle.darkened(0.08) if noddy else WHITE
	var m := a.kit
	m.glow = -2.51  # Without the clay specks, which look like dirt on white.
	var top := Vector3(0, 0.146, 0.072) * g
	a.joint("body", Vector3(0, 0.055, -0.004) * g)
	a.joint("neck", Vector3(0, 0.112, 0.045) * g, "body")
	a.joint("head", top, "neck")
	a._from_here(Figure._along.bind([Vector3(0, 0.075, -0.080) * g, Vector3(0, 0.112, 0.045) * g, top], PackedInt32Array([a.names["body"], a.names["body"], a.names["neck"]])))
	var slim := 1.12 if id == "caspian" else 1.0
	a.loft([Vector3(0, 0.080, -0.105) * g, Vector3(0, 0.079, -0.050) * g, Vector3(0, 0.086, 0.006) * g, Vector3(0, 0.106, 0.044) * g, Vector3(0, 0.128, 0.062) * g, Vector3(0, 0.148, 0.070) * g],
			[Vector2(0.013, 0.011) * g, Vector2(0.032, 0.028) * g * slim, Vector2(0.040, 0.037) * g * slim, Vector2(0.033, 0.035) * g * slim, Vector2(0.0235, 0.0245) * g * slim, Vector2(0.0205, 0.0205) * g * slim],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				if noddy:
					return under.lerp(Color("8b8789"), 0.75 * smoothstep(0.78, 0.98, v) * smoothstep(-0.2, 0.5, up))
				return under.lerp(mantle, smoothstep(0.15, 0.40, up) * smoothstep(0.74, 0.64, v) * smoothstep(0.02, 0.10, v)), 14, 16)
	# Head: long and flat on top.
	a.on("head")
	m.glow = Figure.FACE
	var mid := Vector3(0, 0.161, 0.080) * g
	a.loft([Vector3(0, 0.157, 0.056) * g, Vector3(0, 0.162, 0.081) * g, Vector3(0, 0.155, 0.112) * g], [Vector2(0.0205, 0.0205) * g * slim, Vector2(0.0245, 0.0230) * g * slim, Vector2(0.0118, 0.0116) * g * slim],
			func(_u: float, _v: float, p: Vector3) -> Color:
				var q := (p - mid) / (0.0245 * g)
				if noddy:  # White on top, going grey towards the nape, with a hard edge at the brow.
					var cap := smoothstep(0.30, 0.44, q.y + 0.10 * q.z)
					var crown := WHITE.lerp(Color("a9a6a6"), smoothstep(-0.1, -1.0, q.z))
					return BLACK.lerp(under, smoothstep(0.7, -0.4, q.z)).lerp(crown, maxf(cap, 0.8 * smoothstep(-0.55, -0.95, q.z)))
				# A black cap down to the lower edge of the eye. White before it: a line on the crested, a whole brow on the fairy.
				var edge := -0.09 - 0.45 * smoothstep(-0.25, -0.95, q.z)
				var c := WHITE.lerp(BLACK, smoothstep(edge - 0.07, edge + 0.07, q.y))
				if id == "fairy":
					c = c.lerp(WHITE, smoothstep(0.55, 0.72, q.z - 0.10 * absf(q.x) + 0.25 * smoothstep(0.4, 0.9, q.y) - 0.24 * smoothstep(0.30, 0.10, absf(q.y)) * smoothstep(0.15, 0.35, absf(q.x))))  # A black spot before the eye stops short of the bill.
				elif id == "caspian":  # All the way to the bill.
					c = c.lerp(BLACK, smoothstep(-0.30, -0.12, q.y) * smoothstep(0.55, 0.75, q.z))
				elif id == "crested":
					c = c.lerp(WHITE, smoothstep(1.02, 1.14, q.z))
				return c, 16, 10)
	var heavy := 1.32 if id == "caspian" else (0.72 if noddy else 1.0)
	var long := 1.12 if noddy else 1.0
	var tip := Color(k.tip)
	a.loft([Vector3(0, 0.1545, 0.112) * g, Vector3(0, 0.1530, 0.112 + 0.026 * long) * g, Vector3(0, 0.1485, 0.112 + 0.058 * long) * g],
			[Vector2(0.0068, 0.0080) * g * heavy, Vector2(0.0048, 0.0062) * g * heavy, Vector2(0.0012, 0.0014) * g],
			func(_u: float, v: float, _p: Vector3) -> Color: return Color(k.bill).lerp(tip, smoothstep(0.62, 0.78, v) if id != "caspian" else smoothstep(0.55, 0.75, v)), 8, 6)
	a.eyes(Vector3(0.0188 * slim, 0.1655, 0.0915) * g, 0.0068 * g, Color("5a4438"), Vector3(0.84, 0.10, 0.52), 0.78)
	if noddy:  # A white crescent under the eye.
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(0.0194 * s, 0.1610, 0.0905) * g, Vector3(0.0036, 0.0020, 0.0058) * g, WHITE, 6, 4)
	elif id != "fairy":  # The shaggy end of the cap.
		var big := 1.0 if id == "crested" else 0.75
		for j in 3:
			var x := (j - 1.0) * 0.0085
			a.loft([Vector3(x, 0.170 - absf(x) * 0.6, 0.060) * g, Vector3(x * 1.5, 0.163 - absf(x) * 0.8, 0.060 - 0.022 * big) * g, Vector3(x * 1.9, 0.152 - absf(x) * 1.2, 0.060 - 0.041 * big) * g],
					[Vector2(0.0105, 0.0105) * g, Vector2(0.0078, 0.0062) * g, Vector2(0.0016, 0.0016) * g], BLACK, 6, 3)
	# The gift. A silver fish held across the bill.
	a.joint("fish", Vector3(0, 0.150, 0.158) * g, "head")
	var silver := func(_u: float, _v: float, p: Vector3) -> Color: return Color("d9dad6").lerp(Color("85888a"), smoothstep(0.148 * g, 0.152 * g, p.y))
	a.loft([Vector3(-0.030, 0.1495, 0.153), Vector3(-0.010, 0.1500, 0.156), Vector3(0.012, 0.1495, 0.156), Vector3(0.030, 0.1480, 0.152)].map(func(p: Vector3) -> Vector3: return p * g),
			[Vector2(0.0024, 0.0040) * g, Vector2(0.0044, 0.0078) * g, Vector2(0.0036, 0.0060) * g, Vector2(0.0012, 0.0016) * g], silver, 7, 7, Vector3.BACK)
	a.sheet(2, 2, func(u: float, v: float) -> Vector3: return Vector3(0.029 + 0.014 * v - 0.005 * v * (1.0 - absf(u * 2.0 - 1.0)), 0.148 + (u - 0.5) * 0.018 * v, 0.152 - 0.002 * v) * g, Color("a9aaa8"))
	m.ball(Vector3(-0.0245, 0.1510, 0.1580) * g, 0.0014 * g, BLACK, 5, 3)
	m.glow = -2.51
	for s: float in [-1.0, 1.0]:
		# The closed wings run past the tail and cross.
		Plumage.folded(a, s, [Vector3(0.029, 0.106, 0.034) * g, Vector3(0.0370, 0.096, -0.008) * g, Vector3(0.0290, 0.088, -0.070) * g, Vector3(0.0125, 0.087, -0.130) * g, Vector3(-0.0040, 0.089, -0.196) * g],
				[Vector2(0.009, 0.016) * g, Vector2(0.0100, 0.0245) * g, Vector2(0.0085, 0.0175) * g, Vector2(0.0050, 0.0085) * g, Vector2(0.0012, 0.0018) * g], func(u: float, v: float, _p: Vector3) -> Color:
					var low := 1.0 - absf(u - 0.5) * 2.0  # The path runs backwards, so u is 0 along the upper edge.
					var c := mantle.lightened(0.10 * smoothstep(0.3, 0.9, sin(v * 26.0 + low * 3.0)))
					c = c.lerp(quill, smoothstep(0.50, 0.64, v))
					return c if noddy else c.lerp(WHITE, 0.85 * smoothstep(0.80, 0.95, low) * smoothstep(0.30, 0.4, v) * smoothstep(0.62, 0.5, v)), 8, 9)
		Plumage.spread(a, s, Vector3(0.026, 0.104, 0.024) * g, 0.355 * g, 0.088 * g, func(along: float, across: float, _p: Vector3) -> Color:
			var c := mantle.lerp(WHITE, 0.0 if noddy else 0.55 * smoothstep(0.7, 0.95, across) * smoothstep(0.7, 0.5, along))
			return c.lerp(quill, smoothstep(0.62, 0.90, along) * (1.0 if noddy else 0.85)), 1.0, 0.95, 0, 14, 4)
		Plumage.leg(a, s, Vector3(0.015, 0.060, -0.004) * g, Vector3(0.016, 0, 0.004) * g, 0.0040 * g, 0.020 * g, Color(k.legs), 0.0095 * g, under, true)
		m.tube([Vector3(0.016 * s, 0.0032, 0.003) * g, Vector3(0.016 * s, 0.0024, 0.023) * g], [0.0036 * g, 0.0020 * g], Color(k.legs), 4, 1)  # The middle toe, so that the web has something to hang from.
	# Forked, and for the noddy a wedge with a small notch.
	Plumage.tail(a, Vector3(0, 0.083, -0.085) * g, Vector3(0, 0.080, -(0.190 if id != "caspian" else 0.172)) * g, 0.020 * g, (0.050 if not noddy else 0.036) * g, func(_x: float, y: float, _p: Vector3) -> Color:
		return quill if noddy else WHITE.lerp(mantle, 0.35 * smoothstep(0.3, 0.9, y)), {"crested": -0.9, "fairy": -1.0, "caspian": -0.45, "noddy": 0.6}[id], 6, 5)


static func bow(a: Animal, body: float, neck: float, head: float, k := 1.0) -> void:
	a.tilt("body", Vector3(body * k, 0, 0))
	a.tilt("neck", Vector3(neck * k, 0, 0))
	a.tilt("head", Vector3(head * k, 0, 0))


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":  # Small quick steps, tail well clear of the sand.
			a.usual(what, t)
			bow(a, 0.05, 0.05, -0.10)
		"habit":  # Bows with a small fish held out across its bill, waits, and offers it again. A noddy nods.
			a.open_wings(0.0)
			a.breathe()
			var u := fposmod(t, 6.0)
			var tall := Animal.during(u, 0.2, 1.7, 0.5)
			var low := Animal.during(u, 1.4, 4.9, 0.6)
			var nod := low * (0.5 - 0.5 * cos((u - 2.0) * 5.0)) * smoothstep(2.0, 2.3, u)
			bow(a, -0.20, -0.22, 0.38, tall)
			bow(a, 0.22, 0.50, 0.12, low)
			a.tilt("neck", Vector3(-0.20 * nod, 0, 0))
			a.tilt("head", Vector3(-0.12 * nod, 0, 0))
			a.tilt("tail", Vector3(0.22 * low, 0, 0))
			a.show_part("fish")
		"gentle":  # A few steps nearer, a pause, a few more, and it settles its feathers.
			a.open_wings(0.0)
			var near := (0.055 * smoothstep(0.15, 0.75, t) + 0.045 * smoothstep(1.25, 1.75, t)) * smoothstep(4.0, 3.3, t)
			var step := Animal.during(t, 0.1, 0.8, 0.12) + Animal.during(t, 1.2, 1.8, 0.12) + Animal.during(t, 3.25, 4.0, 0.12)
			a.slide("all", Vector3(0, 0, near))
			a.tilt("all", Vector3(0, 0, 0.09 * step * sin(t * 24.0)))
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.45 * step * sin(t * 24.0 + (0.0 if leg == "leg_l" else PI)), 0, 0))
			var fluff := Animal.during(t, 1.9, 3.2, 0.35)
			a.swell("body", Vector3(1.0 + 0.10 * fluff, 1.0 + 0.05 * fluff, 1.0 + 0.04 * fluff))
			a.tilt("tail", Vector3(0, 0.30 * fluff * sin(t * 26.0), 0))
			a.watch("head", 0.6 * Animal.during(t, 0.0, 3.6, 0.6))
			a.tilt("head", Vector3(0, 0, 0.28 * fluff))
		"sleep":
			a.open_wings(0.0)
			a.shut = true
			a.breathe("body", 0.03, 0.24)
			var g: float = KINDS[a.kind].big
			a.slide("body", Vector3(0, -0.036 * g, 0))
			for leg: String in ["leg_l", "leg_r"]:
				a.swell(leg, Vector3(0.6, 0.15, 0.6))
				a.slide(leg, Vector3(0, -0.049 * g, 0))
			bow(a, 0.0, -0.25, 0.20)
			a.slide("neck", Vector3(0, -0.016, -0.006) * g)
			a.tilt("head", Vector3(0, 2.7, 0))
			a.slide("head", Vector3(0, -0.012, -0.008) * g)
		"fly":  # Deep slow beats, the body lifting on each, and the bill pointing down at the water.
			a.usual(what, t)
			bow(a, 0.04, 0.50, -0.22)
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.25, 0, 0))
				a.slide(leg, Vector3(0, 0.008, -0.004))
		"wary":
			a.usual(what, t)
			bow(a, -0.12, -0.15, 0.24)
		_:
			a.usual(what, t)
			if a.kind == 2:  # Noddies nod.
				var beat := fposmod(a.clock / 5.0, 1.0)
				a.tilt("head", Vector3(0.30 * Animal.during(beat, 0.4, 0.62, 0.03) * (0.5 - 0.5 * cos(beat * 5.0 * TAU * 1.6)), 0, 0))
