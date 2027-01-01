extends RefCounted
## An eastern reef egret: a low, stout heron with a thick bill and short thick legs, that comes in charcoal and in white. The
## white-faced heron of the same shores is slimmer and taller, with longer legs. The neck always has a kink in it.

const KINDS := [
	{"id": "dark", "name": "Dark", "coat": "5e5d62", "deep": "47464b", "belly": "525157", "mask": "5e5d62", "quill": "57565b", "legs": "7c7b66", "bill": "65594a", "low": "8c7c58", "skin": "a5a860", "eye": "ecc846"},
	{"id": "white", "name": "White", "coat": "f4efe4", "deep": "dcd8cd", "belly": "efeadf", "mask": "f4efe4", "quill": "f4efe4", "legs": "8f8e64", "bill": "c2a354", "low": "d0b670", "skin": "b0b468", "eye": "ecc846"},
	{"id": "heron", "name": "White-faced heron", "coat": "929aa1", "deep": "6b7682", "belly": "c6c2be", "mask": "f3efe6", "quill": "454b55", "legs": "a3966c", "bill": "2b2b30", "low": "85888c", "skin": "7f8462", "eye": "efe0a0"},
	{"id": "mottled", "name": "Mottled", "coat": "ece8de", "deep": "686a70", "belly": "e9e5da", "mask": "ece8de", "quill": "ece8de", "legs": "8f8e64", "bill": "b09657", "low": "bca468", "skin": "aaae62", "eye": "ecc846"},
]
const ABOUT := {"size": 0.85, "coat": "feather", "speed": 0.35, "gait": "strut", "stride": 0.30, "flap": {"rate": 2.5, "high": 0.55, "low": 0.45, "glide": 0.25}, "perch": true, "reach": 0.7}


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var heron: bool = k.id == "heron"
	var mottled: bool = k.id == "mottled"
	var coat := Color(k.coat)
	var deep := Color(k.deep)
	var belly := Color(k.belly)
	var mask := Color(k.mask)
	var quill := Color(k.quill)
	var legs := Color(k.legs)
	var bill := Color(k.bill)
	var skin := Color(k.skin)
	var bronze := Color("a08072")
	var m := a.kit
	var calm := -2.51 if k.id != "dark" else 0.0  # Without the clay specks, which look like dirt on a white bird.
	m.glow = calm
	# The heron stands higher on its legs and is slimmer all through.
	var y := 0.330 if heron else 0.285
	var slim := 0.88 if heron else 1.0
	var patch := func(p: Vector3) -> float:  # Whole feathers, white or grey, and never the same on both sides.
		if not mottled:
			return 0.0
		var q := (p * 38.0).round()
		return smoothstep(0.60, 0.72, fposmod(sin(q.dot(Vector3(12.99, 78.23, 37.72))) * 43758.5, 1.0) + 0.16 * signf(p.y - y - 0.02) * signf(0.12 - absf(p.y - y - 0.05)))
	a.joint("body", Vector3(0, y, 0))
	a.loft([Vector3(0, y + 0.000, -0.165), Vector3(0, y + 0.020, -0.085), Vector3(0, y + 0.050, 0.020), Vector3(0, y + 0.092, 0.095)],
			[Vector2(0.030, 0.026), Vector3(0.068, 0.056, 0.062), Vector3(0.082, 0.070, 0.082), Vector2(0.056, 0.060)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := belly.lerp(coat, smoothstep(-0.65, 0.15, up)).lerp(deep, 0.9 * patch.call(p))
				return c.lerp(bronze, (0.75 if heron else 0.0) * smoothstep(-0.3, -0.8, up) * smoothstep(0.02, 0.09, p.z)), 12, 8)
	# The neck goes back, up and forward: a kink a third of the way down from the head.
	var neck := [Vector3(0, y + 0.105, 0.095), Vector3(0, y + 0.200, 0.150), Vector3(0, y + 0.300, 0.128), Vector3(0, y + 0.395, 0.070), Vector3(0, y + 0.487, 0.096)]
	if heron:
		neck = [Vector3(0, y + 0.105, 0.090), Vector3(0, y + 0.200, 0.138), Vector3(0, y + 0.290, 0.118), Vector3(0, y + 0.375, 0.078), Vector3(0, y + 0.452, 0.096)]
	var top: Vector3 = neck[4]
	a.bend("neck", neck, "body")
	var thin := 0.85 if heron else 1.0
	a.loft([Vector3(0, y + 0.065, 0.050)] + neck + [top + Vector3(0, 0.014, 0.024)], [0.064, 0.054 * thin, 0.0375 * thin, 0.029 * thin, 0.0275 * thin, 0.026, 0.024],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := coat.lerp(deep, 0.75 * patch.call(p))
				if heron:  # White runs down the front to a point half way down, and there it turns bronze.
					c = coat.lerp(deep, 0.35 * smoothstep(0.3, 0.9, up))
					c = c.lerp(bronze.lightened(0.15), 0.8 * smoothstep(-0.45, -0.85, up) * smoothstep(0.62, 0.45, v))
					c = c.lerp(mask, smoothstep(0.0, 0.12, lerpf(-1.05, 0.42, smoothstep(0.42, 0.90, v)) - up))
				elif not mottled and k.id == "dark":
					c = c.lerp(Color("d8d4ca"), 0.9 * smoothstep(-0.93, -0.99, up) * smoothstep(0.72, 0.80, v))
				return c, 9, 15)
	# Head: long, low and flat, with the bill as long again and half more.
	a.joint("head", top + Vector3(0, 0.004, 0.004), "neck_4")
	m.glow = Figure.FACE
	a.loft([top + Vector3(0, 0.010, -0.018), top + Vector3(0, 0.019, 0.022), top + Vector3(0, 0.014, 0.066)],
			[Vector2(0.0245, 0.0235), Vector3(0.0310, 0.0270, 0.0265), Vector3(0.0175, 0.0155, 0.0150)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := coat.lerp(deep, 0.8 * patch.call(p * 1.6))
				if heron:
					c = mask.lerp(coat.lerp(deep, 0.75), smoothstep(0.52, 0.72, up) * smoothstep(0.060, 0.045, p.z - top.z))
				return c.lerp(skin, smoothstep(0.034, 0.042, p.z - top.z) * smoothstep(0.42, 0.22, absf(up - 0.02))), 12, 7)
	var stout := 0.82 if heron else 1.0
	a.loft([top + Vector3(0, 0.0150, 0.066), top + Vector3(0, 0.0095, 0.110), top + Vector3(0, 0.0030, 0.166)],
			[Vector3(0.0125, 0.0125, 0.0040) * stout, Vector3(0.0090, 0.0085, 0.0035) * stout, Vector3(0.0022, 0.0020, 0.0015)],
			func(_u: float, v: float, _p: Vector3) -> Color: return bill.lerp(bill.darkened(0.35), smoothstep(0.65, 0.95, v)), 8, 5)
	var low := Color(k.low)
	a.loft([top + Vector3(0, 0.0060, 0.062), top + Vector3(0, 0.0045, 0.108), top + Vector3(0, 0.0010, 0.160)],
			[Vector3(0.0115, 0.0040, 0.0075) * stout, Vector3(0.0082, 0.0030, 0.0060) * stout, Vector3(0.0020, 0.0015, 0.0018)],
			func(_u: float, v: float, _p: Vector3) -> Color: return low.lerp(bill.darkened(0.30), smoothstep(0.55 if not heron else 0.35, 0.90, v)), 8, 5)
	m.glow = calm
	a.on("head")
	a.eyes(top + Vector3(0.0222, 0.0240, 0.033), 0.0106, Color(k.eye), Vector3(0.88, 0.05, 0.42), 0.55)
	if heron:  # A smooth nape: its long plumes are on the back and the breast.
		a.loft([top + Vector3(0, 0.014, -0.014), top + Vector3(0, 0.004, -0.032), top + Vector3(0, -0.006, -0.044)], [Vector2(0.015, 0.012), Vector2(0.009, 0.008), Vector2(0.003, 0.003)], coat.lerp(deep, 0.75), 6, 4)
	else:
		a.loft([top + Vector3(0, 0.014, -0.016), top + Vector3(0, 0.000, -0.042)], [Vector2(0.015, 0.011), Vector2(0.004, 0.003)], coat, 6, 3)
	# Folded wings, meeting over the tail.
	var long := 0.030 if heron else 0.0
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		Plumage.folded(a, s, [Vector3(0.056 * slim, y + 0.088, 0.078), Vector3(0.080 * slim, y + 0.052, 0.000), Vector3(0.058 * slim, y + 0.022, -0.120), Vector3(0.018, y - 0.012, -0.235 - long)],
				[Vector2(0.018, 0.030), Vector2(0.022, 0.062), Vector2(0.020, 0.044), Vector2(0.006, 0.010)], func(u: float, v: float, p: Vector3) -> Color:
					var c := coat.lerp(deep, 0.35 * smoothstep(0.2, 0.9, sin(v * 30.0 + absf(sin(u * TAU * 1.5)) * 2.0)) if not mottled else 0.95 * patch.call(p))
					return c.lerp(quill, smoothstep(0.62, 0.74, v + 0.22 * (0.5 - absf(u - 0.5) * 2.0) * -1.0)), 8, 8)
		if heron:  # Plumes lie over the closed wing.
			a.loft([Vector3(0.026 * s, y + 0.108, 0.020), Vector3(0.036 * s, y + 0.082, -0.080), Vector3(0.030 * s, y + 0.038, -0.190)], [Vector2(0.026, 0.016), Vector2(0.018, 0.012), Vector2(0.003, 0.003)], Color("9aa2a9"), 6, 6)
		Plumage.spread(a, s, Vector3(0.052, y + 0.082, 0.035), 0.56 if heron else 0.50, 0.215, func(along: float, across: float, p: Vector3) -> Color:
			var c := coat.lerp(deep, 0.20 * smoothstep(0.2, 0.9, sin(across * 26.0)) if not mottled else 0.95 * patch.call(p))
			return c.lerp(quill, maxf(smoothstep(0.50, 0.60, across), smoothstep(0.62, 0.70, along))), 0.10, 0.15, 0, 10, 4)
		Plumage.leg(a, s, Vector3(0.034, y - 0.022, -0.012), Vector3(0.036, 0, 0.006), 0.0088 if heron else 0.0100, 0.068, legs, 0.030, belly.lerp(deep, 0.6 * patch.call(Vector3(s * 0.04, 0.2, 0.1))))
	a.on("body")  # The tail does almost nothing.
	a.loft([Vector3(0, y + 0.002, -0.150), Vector3(0, y - 0.014, -0.205), Vector3(0, y - 0.032, -0.255 - long * 0.7)], [Vector2(0.028, 0.018), Vector2(0.032, 0.011), Vector2(0.026, 0.006)],
			func(_u: float, _v: float, p: Vector3) -> Color: return (Color("5c646e") if heron else coat).lerp(deep, 0.9 * patch.call(p)), 8, 4)


## Bends the four neck joints one by one, and the head.
static func bow(a: Animal, neck: Vector4, head: float, k := 1.0) -> void:
	for i in 4:
		a.tilt("neck_%d" % (i + 1), Vector3(neck[i] * k, 0, 0))
	a.tilt("head", Vector3(head * k, 0, 0))


const SUNK := Vector4(0.50, -1.10, -0.10, 1.40)  ## The neck folded down between the shoulders.


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":  # Slow high steps. The neck goes forward and back with them.
			a.usual(what, t)
			var k := a.way / float(a.about.stride)
			for leg: String in ["leg_l", "leg_r"]:
				var f := fposmod(k + (0.0 if leg == "leg_l" else 0.5), 1.0)
				a.slide(leg, Vector3(0, 0.022 * sin(clampf((f - 0.6) / 0.4, 0.0, 1.0) * PI), 0))
			var reach := sin(k * TAU * 2.0) * clampf(a.pace * 4.0, 0.0, 1.0)
			bow(a, Vector4(0.12 + 0.09 * reach, 0.0, -0.05, 0.05), -0.12 - 0.09 * reach)
			a.glance("head", 0.30, 3.6, 0.05)
		"habit":  # Freezes, leans, one quick stab, and swallows with its bill up. Then it starts again.
			a.open_wings(0.0)
			var u := fposmod(t, 7.0)
			var lean := smoothstep(0.3, 2.2, u) * smoothstep(4.0, 3.4, u)
			var stab := smoothstep(2.95, 3.07, u) * smoothstep(3.75, 3.35, u)
			var gulp := Animal.during(u, 3.9, 5.3, 0.35)
			a.tilt("body", Vector3(0.34 * lean * (1.0 - stab) + 0.60 * stab, 0, 0))
			bow(a, Vector4(-0.55, 0.30, 0.30, 0.45), -0.35, lean * (1.0 - stab))
			bow(a, Vector4(0.62, 1.05, 0.48, -0.78), -0.62, stab)
			bow(a, Vector4(-0.10, 0.05, 0.05, -0.15), -0.75 + 0.10 * sin(u * 11.0), gulp)
			a.breathe("body", 0.006, 0.3)
		"gentle":  # One wing and the leg under it go out and back together, long and slow.
			var k := Animal.during(t, 0.0, 3.6, 0.9)
			a.swell("wing_l", Vector3.ONE * 0.001)
			a.swell("folded_r", Vector3.ONE * maxf(1.0 - smoothstep(0.0, 0.35, k), 0.001))
			a.swell("wing_r", Vector3.ONE * maxf(smoothstep(0.05, 0.75, k), 0.001))
			a.tilt("wing_r", Vector3(0.10, 0.62, -0.62) * k)
			a.tilt("tip_r", Vector3(0, 0.35, -0.10) * k)
			a.tilt("leg_r", Vector3(1.0 * k, 0, 0))
			a.slide("leg_r", Vector3(0.004, 0.035, 0) * k)
			a.tilt("all", Vector3(0, 0, 0.09 * k))
			a.slide("all", Vector3(0.012 * k, 0, 0))
			bow(a, Vector4(-0.25, 0.10, 0.10, 0.20), -0.10, k)
			a.watch("head", 0.5 * k)
		"sleep":  # Hunched on both legs with its neck folded away.
			a.open_wings(0.0)
			a.shut = true
			a.breathe("body", 0.025, 0.2)
			a.tilt("body", Vector3(-0.12, 0, 0))
			bow(a, SUNK, -0.62)
			a.slide("neck_1", Vector3(0, -0.045, -0.015))
		"fly":  # Neck folded into the shoulders, feet trailing past the tail.
			a.usual(what, t)
			bow(a, SUNK, -0.95)
			a.slide("neck_1", Vector3(0, -0.045, -0.015))
			a.tilt("body", Vector3(0.24, 0, 0))
			for wing: String in ["wing_l", "wing_r"]:
				a.tilt(wing, Vector3(-0.24, 0, 0))
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.12, 0, 0))
		"wary":  # Tall and thin.
			a.usual(what, t)
			bow(a, Vector4(-0.30, -0.25, 0.30, 0.10), 0.12)
		_:  # Stands about, and now and then sinks its neck into its shoulders.
			a.usual(what, t)
			var beat := a.clock / 8.0
			var sunk := smoothstep(0.0, 0.10, fposmod(beat, 1.0))
			var now := lerpf(1.0 if a.chance(floorf(beat) - 1.0) > 0.0 else 0.15, 1.0 if a.chance(floorf(beat)) > 0.0 else 0.15, sunk)
			bow(a, SUNK * 0.8, -0.58, now * (0.0 if t < 1.5 else smoothstep(1.5, 3.0, t)))
