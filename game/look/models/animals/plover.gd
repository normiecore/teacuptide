extends RefCounted
## A small beach plover: a round body on quick legs, a big round head, a large dark eye and a short bill. Which one it is shows
## in the head and breast: a black hood, a chestnut cap, two bands, or a black mask and a Y.

const KINDS := [
	{"id": "red_capped", "name": "Red-capped", "big": 0.80, "back": "a08c74", "quill": "5f544b", "bill": "2a272a", "tip": "2a272a", "legs": "4b484a", "ring": ""},
	{"id": "hooded", "name": "Hooded", "big": 1.0, "back": "b1a490", "quill": "4c4642", "bill": "ad5b48", "tip": "2a272a", "legs": "bd9788", "ring": "a8564a"},
	{"id": "double_banded", "name": "Double-banded", "big": 0.92, "back": "8a7660", "quill": "51473f", "bill": "2a272a", "tip": "2a272a", "legs": "8f8c68", "ring": ""},
	{"id": "black_fronted", "name": "Black-fronted dotterel", "big": 0.85, "back": "8d7b67", "quill": "3f3835", "bill": "ad5b48", "tip": "2a272a", "legs": "ba9a8c", "ring": "a8564a"},
]
const ABOUT := {"size": 0.22, "coat": "feather", "speed": 0.55, "gait": "strut", "stride": 0.080, "bob": 0.0, "flap": {"rate": 6.0, "high": 0.60, "low": 0.55, "glide": 0.10}, "reach": 0.5}
const WHITE := Color("f4efe4")
const BLACK := Color("26232a")
const RUST := Color("8f6448")


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var id: String = k.id
	var g: float = k.big
	var back := Color(k.back)
	var quill := Color(k.quill)
	var m := a.kit
	m.glow = -2.51  # Without the clay specks, which look like dirt on white.
	var nape := Vector3(0, 0.117, 0.038) * g
	a.joint("body", Vector3(0, 0.058, -0.004) * g)
	a.joint("neck", Vector3(0, 0.094, 0.024) * g, "body")
	a.joint("head", nape, "neck")
	a._from_here(Figure._along.bind([Vector3(0, 0.070, -0.060) * g, Vector3(0, 0.094, 0.024) * g, nape], PackedInt32Array([a.names["body"], a.names["body"], a.names["neck"]])))
	var rows := 23.0
	a.loft([Vector3(0, 0.071, -0.064) * g, Vector3(0, 0.071, -0.022) * g, Vector3(0, 0.079, 0.010) * g, Vector3(0, 0.092, 0.027) * g, Vector3(0, 0.105, 0.035) * g, Vector3(0, 0.118, 0.040) * g],
			[Vector2(0.012, 0.010) * g, Vector2(0.033, 0.029) * g, Vector2(0.036, 0.034) * g, Vector2(0.031, 0.031) * g, Vector2(0.0245, 0.0245) * g, Vector2(0.0205, 0.0205) * g],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var w := (v * (rows + 6.0) - 3.0) / rows * 5.0  # 0 at the rump, 3 at the shoulder, 5 under the head.
				var c := WHITE.lerp(back, smoothstep(0.0, 0.25, up) * smoothstep(3.95, 3.7, w))
				if id == "hooded":  # White over the back of the neck, and below it a black collar that forks on to the breast.
					var low := lerpf(2.55, 3.10, smoothstep(-0.5, 0.3, up))
					c = c.lerp(BLACK, smoothstep(low - 0.1, low + 0.1, w) * smoothstep(low + 0.85, low + 0.65, w) * smoothstep(-0.72, -0.55, up))
					return c.lerp(BLACK, smoothstep(4.25, 4.45, w + 0.5 * smoothstep(0.3, -0.4, up) - 1.5 * smoothstep(0.0, 0.5, up)))
				if id == "red_capped":  # Chestnut down the back of the neck to a small dark mark at each side of the breast.
					c = c.lerp(RUST, smoothstep(3.3, 3.5, w) * smoothstep(-0.10, 0.10, up))
					return c.lerp(BLACK.lerp(RUST, 0.25), smoothstep(2.85, 3.05, w) * smoothstep(3.7, 3.5, w) * smoothstep(0.42, 0.28, absf(up + 0.12)))
				if id == "double_banded":  # A narrow black band above and a broad chestnut one below.
					c = c.lerp(back, smoothstep(3.3, 3.6, w) * smoothstep(0.35, 0.55, up))
					c = c.lerp(BLACK, smoothstep(3.55, 3.70, w) * smoothstep(4.20, 4.05, w) * smoothstep(0.60, 0.45, up))
					return c.lerp(RUST, smoothstep(2.10, 2.30, w) * smoothstep(3.15, 3.0, w) * smoothstep(0.15, 0.0, up))
				# A black Y: from behind the neck, round both sides, to meet on the breast and run down it.
				var line := lerpf(3.05, 4.7, smoothstep(-0.95, 0.35, up))
				c = c.lerp(back, smoothstep(3.3, 3.6, w) * smoothstep(line, line - 0.4, w) * smoothstep(-0.2, 0.1, up))
				c = c.lerp(BLACK, smoothstep(0.52, 0.36, absf(w - line)))
				return c.lerp(BLACK, smoothstep(-0.80, -0.90, up) * smoothstep(1.7, 2.0, w) * smoothstep(3.2, 3.0, w)), 14, int(rows))
	a.on("head")
	m.glow = Figure.FACE
	var mid := Vector3(0, 0.1310, 0.046) * g
	a.loft([Vector3(0, 0.1285, 0.030) * g, Vector3(0, 0.1330, 0.046) * g, Vector3(0, 0.1290, 0.068) * g], [Vector2(0.0212, 0.0212) * g, Vector2(0.0262, 0.0250) * g, Vector2(0.0118, 0.0112) * g],
			func(_u: float, _v: float, p: Vector3) -> Color:
				var q := (p - mid) / (0.0262 * g)
				var side := absf(q.x)
				if id == "hooded":
					return BLACK.lerp(WHITE, smoothstep(-0.30, -0.45, q.z) * smoothstep(0.12, -0.05, q.y))
				if id == "red_capped":  # White brow and forehead. A dark line from the bill through the eye.
					var cap := smoothstep(0.38, 0.52, q.y + 1.5 * smoothstep(-0.05, -0.7, q.z)) * smoothstep(0.62, 0.46, q.z)
					var c := WHITE.lerp(RUST, cap)
					c = c.lerp(BLACK, smoothstep(0.42, 0.55, q.y) * smoothstep(0.17, 0.10, absf(q.z - 0.52)))
					return c.lerp(BLACK, smoothstep(0.22, 0.12, absf(q.y - 0.14)) * smoothstep(-0.45, -0.20, q.z) * smoothstep(0.08, 0.16, side))
				if id == "double_banded":
					var c := WHITE.lerp(back, smoothstep(0.50, 0.62, q.y + 1.5 * smoothstep(-0.15, -0.8, q.z)) * smoothstep(0.62, 0.50, q.z))
					c = c.lerp(BLACK, smoothstep(0.45, 0.58, q.y) * smoothstep(0.15, 0.08, absf(q.z - 0.56)))
					return c.lerp(BLACK.lerp(back, 0.35 * smoothstep(0.3, -0.3, q.z)), smoothstep(0.24, 0.14, absf(q.y - 0.12)) * smoothstep(0.12, 0.22, side))
				# The dotterel: a black mask from the bill to the nape, and a pale brow.
				var c := WHITE.lerp(back.darkened(0.12), smoothstep(0.50, 0.66, q.y + 0.10 * smoothstep(0.2, -0.6, q.z)) * smoothstep(0.55, 0.40, q.z))
				c = c.lerp(BLACK, smoothstep(0.38, 0.24, side) * smoothstep(0.42, 0.52, q.y) * smoothstep(0.22, 0.34, q.z))
				return c.lerp(BLACK, smoothstep(0.42, 0.20, absf(q.y - 0.10))), 16, 11)
	var bill := Color(k.bill)
	var tip := Color(k.tip)
	a.loft([Vector3(0, 0.1285, 0.0740) * g, Vector3(0, 0.1275, 0.0860) * g, Vector3(0, 0.1262, 0.0985) * g], [Vector2(0.0058, 0.0056) * g, Vector2(0.0040, 0.0040) * g, Vector2(0.0022, 0.0024) * g],
			func(_u: float, v: float, _p: Vector3) -> Color: return bill.lerp(tip, smoothstep(0.55, 0.65, v)), 7, 6)
	a.eyes(Vector3(0.0182, 0.1360, 0.0565) * g, 0.0074 * g, null, Vector3(0.84, 0.10, 0.52))
	if k.ring != "":
		a.on("eyes")  # The ring shuts with the eye.
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(0.0180 * s, 0.1360, 0.0562) * g, Vector3(0.0062, 0.0086, 0.0086) * g, Color(k.ring), 9, 5)
	m.glow = -2.51
	for s: float in [-1.0, 1.0]:
		var maroon := Color("705850")
		Plumage.folded(a, s, [Vector3(0.024, 0.090, 0.016) * g, Vector3(0.0325, 0.080, -0.012) * g, Vector3(0.024, 0.074, -0.052) * g, Vector3(0.006, 0.069, -0.103) * g],
				[Vector2(0.008, 0.012) * g, Vector2(0.0085, 0.0205) * g, Vector2(0.0075, 0.0145) * g, Vector2(0.0022, 0.0032) * g], func(u: float, v: float, _p: Vector3) -> Color:
					var low := 1.0 - absf(u - 0.5) * 2.0  # The path runs backwards, so u is 0 along the upper edge.
					var c := back.lightened(0.10 * smoothstep(0.2, 0.9, sin(v * 34.0 + low * 4.0)))
					if id == "black_fronted":
						c = c.lerp(maroon, 0.9 * smoothstep(0.62, 0.45, low) * smoothstep(0.10, 0.18, v) * smoothstep(0.58, 0.48, v))
					return c.lerp(quill, smoothstep(0.60, 0.72, v + 0.12 * low)), 8, 8)
		Plumage.spread(a, s, Vector3(0.024, 0.088, 0.006) * g, 0.185 * g, 0.066 * g, func(along: float, across: float, _p: Vector3) -> Color:
			var c := back.lerp(quill, maxf(smoothstep(0.55, 0.70, along), smoothstep(0.62, 0.70, across)))
			return c.lerp(WHITE, smoothstep(0.42, 0.50, across) * smoothstep(0.74, 0.66, across) * smoothstep(0.12, 0.2, along) * smoothstep(0.9, 0.75, along)), 0.75, 0.5, 0, 10, 5)
		Plumage.leg(a, s, Vector3(0.014, 0.060, -0.004) * g, Vector3(0.015, 0, 0.004) * g, 0.0036 * g, 0.018 * g, Color(k.legs), 0.0100 * g, WHITE)
	Plumage.tail(a, Vector3(0, 0.073, -0.050) * g, Vector3(0, 0.066, -0.114) * g, 0.022 * g, 0.030 * g, func(x: float, y: float, _p: Vector3) -> Color:
		return back.lerp(quill, smoothstep(0.4, 0.9, y)).lerp(WHITE, smoothstep(0.72, 0.95, absf(x * 2.0 - 1.0))), 0.25, 6, 4)


static func bow(a: Animal, body: float, neck: float, head: float, k := 1.0) -> void:
	a.tilt("body", Vector3(body * k, 0, 0))
	a.tilt("neck", Vector3(neck * k, 0, 0))
	a.tilt("head", Vector3(head * k, 0, 0))


## Down on the sand with its legs under it and its feathers out.
static func settle(a: Animal, k: float) -> void:
	var g: float = KINDS[a.kind].big
	a.slide("body", Vector3(0, -0.041 * g * k, 0))
	for leg: String in ["leg_l", "leg_r"]:
		a.swell(leg, Vector3(1.0 - 0.3 * k, 1.0 - 0.85 * k, 1.0 - 0.45 * k))
		a.slide(leg, Vector3(0, -0.050 * g * k, 0))
	a.slide("neck", Vector3(0, -0.006, -0.002) * k)


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":  # Legs in a blur, and everything above them held level.
			a.usual(what, t)
			bow(a, 0.10, 0.04, -0.14, clampf(a.pace * 3.0, 0.0, 1.0))
		"habit":  # Runs, stops dead, looks, pecks, and runs back again.
			a.open_wings(0.0)
			var u := fposmod(t, 6.0)
			var out := smoothstep(0.25, 0.80, u) - smoothstep(3.50, 4.05, u)
			var running := Animal.during(u, 0.22, 0.85, 0.10) + Animal.during(u, 3.47, 4.10, 0.10)
			a.slide("all", Vector3(0, 0, 0.16 * out))
			a.tilt("all", Vector3(0, PI * (smoothstep(3.05, 3.30, u) - smoothstep(5.5, 5.75, u)), 0))
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.65 * running * sin(u * 52.0) * (1.0 if leg == "leg_l" else -1.0), 0, 0))
			bow(a, 0.12, 0.05, -0.17, running)
			var look := Animal.during(u, 0.95, 1.60, 0.10) - Animal.during(u, 4.25, 5.2, 0.10)
			a.tilt("head", Vector3(0, 0.55, 0.22) * look)
			for at: float in [1.75, 2.25]:
				bow(a, 0.80, 0.62, 0.32, Animal.during(u, at, at + 0.42, 0.13))
		"gentle":  # Settles on the sand and puffs up, with a small shake to get the feathers straight.
			a.open_wings(0.0)
			var k := Animal.during(t, 0.0, 3.7, 0.7)
			settle(a, k)
			var shake := Animal.during(t, 0.8, 1.5, 0.2)
			a.swell("body", Vector3(1.0 + 0.13 * k, 1.0 + 0.05 * k, 1.0 + 0.06 * k))
			a.tilt("body", Vector3(0, 0, 0.10 * shake * sin(t * 40.0)))
			a.watch("head", 0.5 * k)
			a.shut = t > 2.3 and t < 3.0
		"sleep":
			a.open_wings(0.0)
			a.shut = true
			settle(a, 1.0)
			a.breathe("body", 0.03, 0.25)
			bow(a, 0.0, -0.20, 0.18)
			a.tilt("head", Vector3(0, 2.6, 0))
			a.slide("neck", Vector3(0, -0.013, -0.004))
			a.slide("head", Vector3(0, -0.009, -0.006))
		"fly":
			a.usual(what, t)
			bow(a, 0.05, 0.45, -0.45)
		"wary":
			a.usual(what, t)
			bow(a, -0.14, -0.05, 0.16)
		_:  # Quite still, then a quick bob of the whole bird.
			a.usual(what, t)
			var beat := a.clock / 3.4
			if a.chance(floorf(beat)) > 0.1:
				var nod := Animal.during(fposmod(beat, 1.0), 0.40, 0.50, 0.04)
				bow(a, 0.14, -0.05, -0.12, nod)
