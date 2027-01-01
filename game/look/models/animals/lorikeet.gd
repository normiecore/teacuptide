extends RefCounted
## A lorikeet: a slim, quick, very bright parrot with a pointed tail and a brush on the end of its tongue, for flowers.

const KINDS := [
	{"id": "rainbow", "name": "Rainbow", "head": "3d55a8", "face": "4a68bd", "nape": "a9bd52", "breast": "d9582c", "side": "e6a53c", "belly": "34407f", "vent": "8ea63e", "back": "4a8a3c", "bill": "cf4a32", "tip": "e08a3c", "under": "d8702f", "eye": "c4442c"},
	{"id": "scaly", "name": "Scaly-breasted", "head": "4c8f56", "face": "59a05f", "nape": "5d9a45", "breast": "5b9a43", "side": "5b9a43", "belly": "66a048", "vent": "7ba845", "back": "43843b", "bill": "cf4a35", "tip": "dd7f42", "under": "cf5230", "eye": "c05a30", "scales": "dccb55", "size": 0.80},
	{"id": "musk", "name": "Musk", "head": "4f9450", "face": "4f9450", "nape": "6f8a44", "breast": "6fa650", "side": "d9c34a", "belly": "7bae55", "vent": "86ad4c", "back": "468a40", "bill": "35302f", "tip": "d2452f", "under": "8fae4e", "eye": "a8642f", "crown": "6fa6bd", "band": "c93a30", "size": 0.78},
	{"id": "red_collared", "name": "Red-collared", "head": "4057ab", "face": "4f6cc0", "nape": "cf4a26", "breast": "e0762c", "side": "e4932f", "belly": "2b3239", "vent": "93a442", "back": "478539", "bill": "cf4a32", "tip": "e08a3c", "under": "d8702f", "eye": "c4442c"},
	{"id": "varied", "name": "Varied", "head": "8fa862", "face": "8fa862", "ear": "cfc65a", "lores": "b43c3c", "nape": "93ad55", "breast": "b48a86", "side": "a7ad62", "belly": "93ae5e", "vent": "93ae5e", "back": "578f49", "bill": "d2553a", "tip": "dd8450", "under": "9ab05a", "eye": "b0762f", "crown": "b43c3c", "scales": "d9d273", "ring": "f0ece0", "size": 0.70},
]
const ABOUT := {"size": 0.32, "coat": "feather", "speed": 1.1, "gait": "skip", "stride": 0.13, "leap": 0.030, "tucks": true, "perch": true, "hidden": ["flower"],
		"flap": {"rate": 6.5, "high": 0.65, "low": 0.55, "glide": 0.15, "rhythm": 0.5}}

const SMOOTH := -2.56  ## Kit glow for the feathers: just enough to keep the glaze's dark clay specks off so small a bird.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var c := {}
	for each: String in k:
		if k[each] is String and each != "id" and each != "name":
			c[each] = Color(k[each])
	var m := a.kit
	m.glow = SMOOTH
	# Slim, leaning well forward, and narrowing evenly into the tail.
	a.joint("body", Vector3(0, 0.060, -0.010))
	a.loft([Vector3(0, 0.062, -0.092), Vector3(0, 0.088, -0.046), Vector3(0, 0.133, 0.002), Vector3(0, 0.183, 0.026)],
			[Vector2(0.024, 0.021), Vector2(0.046, 0.043), Vector2(0.053, 0.050), Vector2(0.040, 0.038)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var front: Color = c.breast.lerp(c.side, smoothstep(-0.75, -0.05, up))
				if c.has("scales") or k.id == "musk":
					front = c.breast.lerp(c.side, smoothstep(-0.55, -0.05, up) * smoothstep(0.62, 0.78, v))
				front = front.lerp(c.belly, smoothstep(0.60, 0.50, v)).lerp(c.vent, smoothstep(0.30, 0.20, v))
				if c.has("scales"):
					var row := roundi(v * 16.0)
					var spot := float(row % 2 == 0 and (roundi(u * 14.0) + row / 2) % 2 == 0)
					front = front.lerp(c.scales, spot * smoothstep(0.22, 0.34, v))
				elif k.id == "rainbow":  # Fine dark bars across the breast.
					front = front.darkened(0.16 * float(roundi(v * 16.0) % 2) * smoothstep(0.55, 0.62, v))
				return front.lerp(c.back, smoothstep(0.02, 0.40, up)), 14, 10)
	# Neck and head in one piece, up from the shoulders and over to the face.
	a.joint("head", Vector3(0, 0.180, 0.022), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.176, 0.200, p.y))
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.166, 0.004), Vector3(0, 0.198, 0.020), Vector3(0, 0.222, 0.042), Vector3(0, 0.225, 0.072)],
			[Vector2(0.036, 0.034), Vector3(0.0385, 0.038, 0.034), Vector3(0.0380, 0.040, 0.029), Vector3(0.026, 0.023, 0.021)],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var h: Color = c.head.lerp(c.face, smoothstep(0.55, 0.85, v) * smoothstep(0.7, 0.0, up))
				if c.has("crown"):
					h = h.lerp(c.crown, smoothstep(0.62, 0.80, up + (0.25 if c.has("ear") else 0.0)) * smoothstep(0.34, 0.50, v))
				if c.has("band"):  # Red from the bill, through the eye and back to the ear.
					var line := 0.224 + (p.z - 0.045) * 0.10
					h = h.lerp(c.band, smoothstep(0.012, 0.007, absf(p.y - line)) * smoothstep(0.004, 0.018, p.z))
					h = h.lerp(c.band, smoothstep(0.76, 0.84, v))
				if c.has("ear"):  # Red runs down in front of the eye, and a yellow patch lies over the ear.
					h = h.lerp(c.lores, smoothstep(0.84, 0.92, v) * smoothstep(-0.55, -0.15, up))
					h = h.lerp(c.ear, smoothstep(0.022, 0.012, Vector2(p.y - 0.216, (p.z - 0.038) * 0.8).length()) * smoothstep(0.018, 0.028, absf(p.x)))
				var low := smoothstep(0.34, 0.24, v - 0.20 * smoothstep(-0.2, 0.5, up))
				var neck: Color = c.breast.lerp(c.nape, smoothstep(-0.30, 0.15, up))
				return h.lerp(neck, low), 14, 11)
	a.on("head")
	# The bill hooks over like a parrot's, small and neat.
	a.loft([Vector3(0, 0.226, 0.076), Vector3(0, 0.223, 0.096), Vector3(0, 0.211, 0.108), Vector3(0, 0.196, 0.107)],
			[Vector2(0.0150, 0.0135), Vector2(0.0125, 0.0105), Vector2(0.0075, 0.0070), Vector2(0.0018, 0.0020)],
			func(_u: float, v: float, _p: Vector3) -> Color: return c.bill.lerp(c.tip, smoothstep(0.45, 0.75, v)), 8, 6)
	a.joint("jaw", Vector3(0, 0.213, 0.074), "head")
	a.loft([Vector3(0, 0.212, 0.074), Vector3(0, 0.205, 0.090), Vector3(0, 0.203, 0.097)], [Vector2(0.0105, 0.0085), Vector2(0.0075, 0.0060), Vector2(0.0030, 0.0025)], c.bill.darkened(0.12), 7, 3)
	m.glow = SMOOTH
	a.on("head")
	if c.has("ring"):
		m.glow = Figure.FACE
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(s * 0.0272, 0.231, 0.059), Vector3(0.0065, 0.0135, 0.0135), c.ring, 9, 4)
		m.glow = SMOOTH
	a.eyes(Vector3(0.0290, 0.231, 0.060), 0.0092, c.eye, Vector3(0.86, 0.10, 0.45), 0.68)
	for s: float in [-1.0, 1.0]:
		Plumage.folded(a, s, [Vector3(0.040, 0.166, 0.018), Vector3(0.050, 0.126, -0.016), Vector3(0.033, 0.078, -0.078), Vector3(0.010, 0.050, -0.140)],
				[Vector2(0.010, 0.020), Vector2(0.012, 0.036), Vector2(0.011, 0.021), Vector2(0.004, 0.005)],
				func(u: float, v: float, _p: Vector3) -> Color: return c.back.darkened(0.10 * smoothstep(0.3, 0.9, v) + 0.10 * smoothstep(0.35, 0.05, u) * smoothstep(0.4, 0.6, v)).lightened(0.05 * sin(v * 26.0)), 7, 7)
		# Green from above. What lights up in flight is the underside.
		Plumage.spread(a, s, Vector3(0.034, 0.158, 0.004), 0.205, 0.092, func(along: float, across: float, _p: Vector3) -> Color:
			return c.back.lerp(Color("39463a"), 0.8 * maxf(smoothstep(0.60, 0.95, along), smoothstep(0.75, 1.0, across))), 0.85, 0.55, 0, 8, 3)
		Plumage.spread(a, s, Vector3(0.034, 0.1545, 0.004), 0.205, 0.092, func(along: float, across: float, _p: Vector3) -> Color:
			var w: Color = c.back.lerp(c.under, 0.85 * smoothstep(0.35, 0.60, across) * smoothstep(0.92, 0.70, across) * smoothstep(0.92, 0.65, along))
			return w.lerp(Color("39463a"), 0.8 * maxf(smoothstep(0.72, 0.95, along), smoothstep(0.80, 1.0, across))), 0.85, 0.55, 0, 8, 3)
		_leg(a, s, Vector3(0.022, 0.062, -0.014), 0.0055, 0.024, Color("6f6a66"), 0.020, c.vent)
	# A long pointed tail.
	Plumage.tail(a, Vector3(0, 0.066, -0.088), Vector3(0, 0.020, -0.212), 0.032, 0.022, func(x: float, y: float, _p: Vector3) -> Color:
		return c.back.lerp(c.vent, 0.6 * smoothstep(0.25, 0.5, absf(x - 0.5)) * smoothstep(0.9, 0.3, y)).darkened(0.08 * y), 1.6, 6, 6)
	# The flower it feeds from: a banksia spike. The feet are the middle of this drawing, so it stays upright however the bird hangs.
	a.joint("flower", Vector3.ZERO, "all")
	m.tube([Vector3(0, -0.300, -0.042), Vector3(0, -0.190, -0.036)], [0.012, 0.010], Color("7a6650"), 6, 2)
	a.loft([Vector3(0, -0.195, -0.036), Vector3(0, -0.110, -0.036), Vector3(0, 0.020, -0.036)], [0.034, 0.041, 0.030],
			func(u: float, v: float, _p: Vector3) -> Color: return Color("dda743").lerp(Color("b8752f"), 0.55 * float((roundi(u * 9.0) + roundi(v * 13.0)) % 2)).lerp(Color("b9b56a"), smoothstep(0.75, 1.0, v)), 9, 9)
	for i in 5:
		var w := i * TAU / 5.0 + 0.3
		var d := Vector3(sin(w), 0, cos(w))
		var e := Vector3(cos(w), 0, -sin(w))
		a.sheet(2, 4, func(u: float, v: float) -> Vector3: return Vector3(0, -0.200, -0.036) + d * v * 0.105 + Vector3.UP * 0.060 * v * v + e * (u - 0.5) * 0.026 * sin(PI * clampf(v * 0.85 + 0.15, 0.0, 1.0)), Color("56743f"))


## Two toes in front and two behind, as every parrot has.
static func _leg(a: Animal, s: float, hip: Vector3, thick: float, toe: float, color: Color, thigh: float, feather: Color) -> void:
	var from := Vector3(hip.x * s, hip.y, hip.z)
	var to := Vector3(hip.x * s * 1.05, thick * 0.8, 0.0)
	a.joint("leg_l" if s < 0.0 else "leg_r", from, "all")
	a.kit.tube([from, to], [thick * 1.2, thick], color, 5, 2)
	a.loft([from + Vector3(-0.15 * s * thigh, hip.y * 0.18, 0), from.lerp(to, 0.25), from.lerp(to, 0.58)], [Vector2(thigh * 0.95, thigh * 1.5), Vector2(thigh * 0.85, thigh * 1.15), Vector2(thigh * 0.45, thigh * 0.55)], feather, 7, 3)
	for each: Vector2 in [Vector2(-0.30, 1.0), Vector2(0.34, 0.9), Vector2(-0.42, -0.70), Vector2(0.38, -0.75)]:
		a.kit.tube([to, to + Vector3(each.x * toe, -thick * 0.25, each.y * toe)], [thick * 0.95, thick * 0.60], color, 4, 1)


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("size", 1.0)))  # How big this kind is beside the others.
	match what:
		"habit":  # Hangs head down on a flower and licks it all over, wings half open.
			var sway := 0.05 * sin(a.clock * 1.9)
			var down := 2.35 + sway
			a.open_wings(0.0)
			a.tilt("all", Vector3(down, 1.85, 0))
			a.slide("all", Vector3(0.035, 0.300, -0.010) * float(KINDS[a.kind].get("size", 1.0)))
			a.tilt("flower", Vector3(-down, 0, 0))
			a.show_part("flower")
			var lick := 0.5 + 0.5 * sin(a.clock * 17.0)
			var turned := a.chance(floorf(a.clock * 0.9))
			a.tilt("body", Vector3(0.22, 0, 0))
			a.tilt("head", Vector3(0.80 + 0.14 * lick, 0.30 * turned, 0))
			a.tilt("jaw", Vector3(0.25 * lick, 0, 0))
			for s: float in [-1.0, 1.0]:
				a.tilt("folded_l" if s < 0.0 else "folded_r", Vector3(-0.15, -0.55 * s - 0.06 * s * sin(a.clock * 9.0), 0.25 * s))
		"gentle":  # Sidles up, step by step, bobbing, and has a look at you.
			a.open_wings(0.0)
			var k := Animal.during(t, 0.0, 3.6, 0.9)
			var steps := sin(t * 11.0)
			var moving := smoothstep(0.0, 0.2, t) * smoothstep(1.0, 0.8, t) + smoothstep(2.6, 2.8, t) * smoothstep(3.7, 3.5, t)
			a.slide("all", Vector3(0.10 * k, 0.006 * absf(steps) * moving, 0))
			a.tilt("all", Vector3(0, 0, 0.09 * steps * moving))
			for s: float in [-1.0, 1.0]:
				a.slide("leg_l" if s < 0.0 else "leg_r", Vector3(0, 0.010 * maxf(0.0, steps * s) * moving, 0))
			var bob := k * (1.0 - moving) * (0.5 + 0.5 * sin(t * 10.0))
			a.tilt("body", Vector3(0.24 * bob, 0, 0))
			a.watch("head", 0.6 * k)
			a.tilt("head", Vector3(-0.10 * bob, 0, 0.35 * k * smoothstep(1.0, 1.5, t)))
		"fly":
			a.usual(what, t)
			_level(a, 0.62)
		_:
			a.usual(what, t)


## Flies stretched out flat, not sitting up.
static func _level(a: Animal, much: float) -> void:
	a.tilt("body", Vector3(much, 0, 0))
	a.tilt("head", Vector3(-much * 0.75, 0, 0))
	a.tilt("tail", Vector3(-much * 0.45, 0, 0))
	a.tilt("wing_l", Vector3(-much, 0, 0))
	a.tilt("wing_r", Vector3(-much, 0, 0))
