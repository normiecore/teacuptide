extends RefCounted
## Monty: a satin bowerbird who knows how he looks. Chest out, bill up, a blue bow tie, and one feather on his crown that won't
## lie flat whatever he does.

const FROM := ["bowerbird"]
const KINDS := [
	{"id": "monty", "name": "Monty", "back": "1d2140", "sheen": "3b4a94", "belly": "1b1d38", "wing": "1c1f3b", "tail": "1a1d38", "head": "222852", "bill": "d3dcc0", "eye": "8464e6", "leg": "b0aa82"},
]
const ABOUT := {"size": 0.34, "coat": "feather", "speed": 0.8, "gait": "strut", "stride": 0.15, "bob": 0.014, "flap": {"rate": 5.2, "high": 0.75, "low": 0.55, "glide": 0.3}, "perch": true, "tucks": true, "reach": 0.45,
	"hidden": ["treasure", "gift"], "acts": ["fly", "habit", "gentle", "arrange", "bow", "admire", "accuse", "perform", "laugh", "preen"],
	"face": {"yaw": 0.66, "top": -0.30, "low": 0.04, "slant": -0.05, "nod": -0.10}}
const GIFT := Vector3(0, 0.0062, 0.128)  ## Where he puts the blue thing down.
const TIE := Color("2f7fd6")


static func build(a: Animal, _kind: int) -> void:
	var k: Dictionary = KINDS[0]
	var m := a.kit
	var back := Color(k.back)
	var sheen := Color(k.sheen)
	var belly := Color(k.belly)
	var wing := Color(k.wing)
	var head := Color(k.head)
	# Upright, with a good deal of chest.
	a.joint("body", Vector3(0, 0.084, -0.006))
	a.loft([Vector3(0, 0.086, -0.074), Vector3(0, 0.102, -0.032), Vector3(0, 0.134, 0.012), Vector3(0, 0.178, 0.028)],
			[Vector2(0.022, 0.021), Vector2(0.048, 0.047), Vector3(0.056, 0.047, 0.062), Vector3(0.0380, 0.036, 0.040)], func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var top := back.lerp(sheen, 0.6 * smoothstep(0.3, 0.9, up))
				var shine := 0.45 * smoothstep(-0.55, -0.95, up) * smoothstep(0.45, 0.65, v)  # The light on his chest, which he knows about.
				return belly.lerp(sheen, shine).lerp(top, smoothstep(0.0, 0.30, up)), 18, 10)
	a.joint("head", Vector3(0, 0.176, 0.028), "body")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.186, 0.019), Vector3(0, 0.205, 0.043), Vector3(0, 0.199, 0.073), Vector3(0, 0.196, 0.088)],
			[Vector2(0.0330, 0.0310), Vector3(0.0400, 0.0365, 0.0390), Vector3(0.0285, 0.0230, 0.0240), Vector3(0.0170, 0.0138, 0.0138)], func(u: float, _v: float, _p: Vector3) -> Color:
				return head.lerp(sheen, 0.6 * smoothstep(0.4, 1.0, Figure.up_of(u))), 15, 8)
	var bill := Color(k.bill)
	a.loft([Vector3(0, 0.2015, 0.081), Vector3(0, 0.2010, 0.108), Vector3(0, 0.1920, 0.131)], [Vector3(0.0142, 0.0120, 0.003), Vector3(0.0108, 0.0092, 0.002), Vector3(0.0034, 0.0040, 0.001)], bill, 9, 5)
	a.joint("jaw", Vector3(0, 0.1950, 0.074), "head")
	a.loft([Vector3(0, 0.1977, 0.080), Vector3(0, 0.1970, 0.105), Vector3(0, 0.1908, 0.1255)], [Vector3(0.0134, 0.002, 0.0085), Vector3(0.0097, 0.0015, 0.0062), Vector3(0.0028, 0.001, 0.0022)], bill.darkened(0.12), 7, 4)
	m.glow = 0.0
	a.on("head")
	Face.eyes(a, Vector3(0.0262, 0.2100, 0.0575), 0.0168, {"lid": head.lerp(sheen, 0.7).lightened(0.12), "iris": Color(k.eye), "yaw": ABOUT.face.yaw, "pupil": 0.50})
	# The feather that won't lie flat.
	var root := Vector3(0.004, 0.2345, 0.026)
	a.joint("crest", root, "head")
	a.sheet(4, 7, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 0.0170 * pow(sin(PI * clampf(v * 0.90 + 0.08, 0.0, 1.0)), 0.7)
		return root + Vector3(x + 0.010 * v * v, -0.004 + 0.046 * sin(v * 1.9), -0.004 - 0.030 * v * v + 0.10 * absf(x) * v), func(u: float, v: float, _p: Vector3) -> Color:
			return sheen.lightened(0.10 + 0.25 * v).darkened(0.35 * smoothstep(0.16, 0.0, absf(u - 0.5))))
	# His bow tie.
	a.on("body")
	m.stuff = "cloth"
	var knot := Vector3(0, 0.1595, 0.0705)
	for s: float in [-1.0, 1.0]:
		m.surf(9, 5, func(u: float, v: float) -> Vector3:
			var open := lerpf(0.0035, 0.0150, pow(sin(minf(v, 0.85) / 0.85 * PI * 0.5), 1.2)) * (1.0 if v < 0.99 else 0.55)
			return knot + Vector3(s * (0.003 + 0.0290 * v), sin(u * TAU) * open, cos(u * TAU) * lerpf(0.0035, 0.0060, v) - 0.0120 * v * v), func(_u: float, v: float, _p: Vector3) -> Color:
				return TIE.darkened(0.28 * smoothstep(0.35, 0.0, v)), true)
	m.ball(knot + Vector3(0, 0, 0.0025), Vector3(0.0058, 0.0072, 0.0060), TIE.lightened(0.10), 8, 5)
	m.stuff = ""
	var feathers := func(along: float, across: float) -> Color:
		var c := wing.lerp(back, smoothstep(0.30, 0.10, along)).darkened(0.12 * smoothstep(0.1, 0.9, sin(across * 25.0)))
		return c.lerp(sheen, 0.55 * smoothstep(0.5, 0.9, sin(across * 13.0 + along * 5.0)))
	for s: float in [-1.0, 1.0]:
		Plumage.folded(a, s, [Vector3(0.045, 0.152, 0.018), Vector3(0.0560, 0.122, -0.010), Vector3(0.042, 0.098, -0.062), Vector3(0.020, 0.086, -0.114)],
				[Vector2(0.009, 0.019), Vector2(0.011, 0.037), Vector2(0.011, 0.026), Vector2(0.004, 0.008)], func(u: float, v: float, _p: Vector3) -> Color: return feathers.call(v, 0.1 + 0.9 * (1.0 - absf(u * 2.0 - 1.0))), 9, 8)
		Plumage.spread(a, s, Vector3(0.036, 0.148, -0.002), 0.210, 0.118, func(along: float, across: float, _p: Vector3) -> Color: return feathers.call(lerpf(0.05, 1.0, along), across), 0.35, 0.12, 0, 11, 4)
		Plumage.leg(a, s, Vector3(0.023, 0.085, -0.012), Vector3(0.028, 0, 0.004), 0.0062, 0.033, Color(k.leg), 0.019, belly)
	Plumage.tail(a, Vector3(0, 0.090, -0.070), Vector3(0, 0.060, -0.180), 0.034, 0.064, func(x: float, _y: float, _p: Vector3) -> Color:
		return Color(k.tail).lerp(sheen, 0.3 * smoothstep(0.2, 0.9, sin(x * 25.0))), 0.12, 6, 5)
	var bower: GDScript = Animal.code("bowerbird")
	var hold := Vector3(0, 0.192, 0.131)
	a.joint("treasure", hold, "head")
	bower._treasure(a, "cap", hold, true)
	a.joint("gift", GIFT, "all")
	bower._treasure(a, "cap", GIFT, false)


## The loose feather, always a little behind the rest of him.
static func _crest(a: Animal, much := 1.0) -> void:
	var twitch := Animal.during(fposmod(a.clock, 3.7), 0.4, 0.9, 0.08)
	a.tilt("crest", Vector3(0.07 * sin(a.clock * 2.7) + 0.30 * twitch * sin(a.clock * 30.0), 0, 0.10 * sin(a.clock * 1.9)) * much)


static func _wings(a: Animal, k: float, lift: float, quiver := 0.0) -> void:
	a.open_wings(k)
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		a.tilt("wing_" + side, Vector3(0.10, s * lerpf(1.25, 0.62, k), s * (lift + quiver)))
		a.tilt("tip_" + side, Vector3(0, s * lerpf(0.9, 0.55, k), s * quiver * 1.4))


## Down to the ground in front of him, by `k`, without his feet leaving it.
static func _down(a: Animal, k: float) -> void:
	a.tilt("body", Vector3(0.88 * k, 0, 0))
	a.tilt("head", Vector3(0.42 * k, 0, 0))
	a.slide("body", Vector3(0, -0.012 * k, -0.012 * k))
	a.tilt("tail", Vector3(0.25 * k, 0, 0))


static func act(a: Animal, what: String, t: float) -> void:
	_crest(a)
	match what:
		"go", "run":  # He doesn't walk, he arrives.
			a.usual(what, t)
			var side := sin(a.way / ABOUT.stride * TAU)
			a.tilt("body", Vector3(-0.10, 0.07 * side, 0.04 * side))
			a.tilt("head", Vector3(0.04, -0.07 * side, 0))
			a.tilt("crest", Vector3(0.22 * side, 0, 0))
		"arrange":  # Sets it down, moves it a hair to the left, and back again.
			a.open_wings(0.0)
			a.breathe()
			var c := fposmod(t, 7.0)
			var put := Animal.during(c, 0.5, 1.7, 0.45)
			var nudge := Animal.during(c, 2.9, 4.9, 0.40)
			_down(a, maxf(put, nudge))
			var push := sin((c - 3.2) * 4.2) * Animal.during(c, 3.3, 4.6, 0.2)
			a.tilt("head", Vector3(0, 0.16 * push, 0))
			var think := maxf(Animal.during(c, 1.8, 2.8, 0.25), Animal.during(c, 5.1, 6.8, 0.3))
			a.tilt("head", Vector3(0.38 * think, 0, 0.34 * think * (1.0 if c < 4.0 else -1.0)))
			a.tilt("jaw", Vector3(0.22 * Animal.during(c, 1.0, 1.5, 0.12), 0, 0))
			if c < 1.15:
				a.show_part("treasure", smoothstep(0.0, 0.2, c))
			else:
				a.show_part("gift", smoothstep(7.0, 6.75, c))
				a.slide("gift", Vector3(0.012 * push, 0, 0))
				a.tilt("gift", Vector3(0, 0.6 * push, 0))
		"bow":  # One foot back, one wing across, and held a little longer than it needs to be.
			var k := Animal.during(t, 0.1, 3.0, 0.6)
			a.open_wings(0.85 * k)
			for s: float in [-1.0, 1.0]:
				var side := "l" if s < 0.0 else "r"
				a.tilt("wing_" + side, Vector3(0.1, s * 0.85, s * 0.30) * k)
				a.tilt("tip_" + side, Vector3(0, s * 0.6, 0) * k)
			a.tilt("body", Vector3(0.80 * k, 0, 0))
			a.tilt("head", Vector3(0.30 * k, 0, 0))
			a.tilt("tail", Vector3(-0.35 * k, 0, 0))
			a.tilt("crest", Vector3(0.55 * k, 0, 0))
			a.lids = 0.75 * k
			a.breathe("body", 0.01)
		"admire":  # A step back, and his head on one side. Then on the other.
			a.open_wings(0.0)
			a.breathe()
			a.show_part("gift")
			var back := smoothstep(0.1, 0.7, t)
			a.slide("all", Vector3(0, 0.014 * Animal.arc(back), -0.045 * back))
			a.slide("gift", Vector3(0, 0, 0.045 * back))
			var beat := t / 1.7
			var side := lerpf(1.0 if int(beat) % 2 else -1.0, -1.0 if int(beat) % 2 else 1.0, smoothstep(0.0, 0.2, fposmod(beat, 1.0)))
			a.tilt("body", Vector3(-0.12 * back, 0, 0))
			a.tilt("head", Vector3(0.42 * back, 0.10 * side, 0.36 * side * back))
		"accuse":  # Leans right in, bill first, with a stab of it for every word.
			a.open_wings(0.0)
			var k := smoothstep(0.0, 0.45, t)
			var jab := pow(maxf(0.0, sin(t * 6.5)), 3.0) * (1.0 if fposmod(t, 2.6) < 1.6 else 0.0)
			a.tilt("body", Vector3(0.48 * k + 0.07 * jab, 0, 0))
			a.tilt("head", Vector3(-0.26 * k, 0, 0))
			a.watch("head", 0.35 * k)
			a.slide("head", Vector3(0, 0.002, 0.012 * jab) * k)
			a.tilt("tail", Vector3(0.65 * k, 0, 0))
			a.tilt("crest", Vector3(-0.35 * k + 0.4 * jab, 0, 0))
			a.tilt("jaw", Vector3(0.22 * jab, 0, 0))
		"habit", "perform":  # Wings half open, a hop to each side, a turn, and a look to see who is watching.
			var c := fposmod(t, 5.2)
			var on_ := Animal.during(c, 0.2, 4.6, 0.35)
			var buzz := sin(a.clock * 55.0) * Animal.during(c, 0.6, 3.0, 0.2)
			_wings(a, on_, 0.30, 0.09 * buzz)
			var beat := fposmod(c, 0.5) / 0.5
			var hopping := float(c > 1.0 and c < 3.0)
			var hop := Animal.arc(beat) * hopping
			var side := 1.0 if int(c / 0.5) % 2 else -1.0
			a.slide("all", Vector3(0.018 * side * hop, 0.026 * hop, 0))
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.45 * hop, 0, 0))
			a.tilt("all", Vector3(0, TAU * smoothstep(3.0, 3.9, c), 0.10 * side * hop))
			a.tilt("body", Vector3(0.10 * on_, 0, 0))
			a.tilt("head", Vector3(-0.22 * on_, 0, 0.24 * on_ * sin(t * 2.4)))
			a.tilt("tail", Vector3(0.60 * on_, 0, 0))
			a.tilt("crest", Vector3(0.5 * hop, 0, 0))
		"laugh":  # As somebody else laughed: all at once, head back, and too long.
			var on_ := smoothstep(0.0, 0.25, t)
			var ha := absf(sin(t * 7.0)) * (1.0 if fposmod(t, 2.4) < 1.7 else 0.2) * on_
			_wings(a, 0.35 * on_, 0.20 + 0.10 * ha)
			a.tilt("body", Vector3(-0.16 * on_ + 0.05 * ha, 0, 0.03 * sin(t * 3.5)))
			a.tilt("head", Vector3(-0.30 * on_ + 0.10 * ha, 0, 0.08 * sin(t * 1.8)))
			a.tilt("jaw", Vector3(0.10 * on_ + 0.26 * ha, 0, 0))
			a.tilt("crest", Vector3(0.25 * ha, 0, 0))
			a.lids = 0.55 * on_
		"preen":  # One feather of his wing, put straight. It was straight.
			a.open_wings(0.0)
			a.breathe()
			var k := Animal.during(t, 0.1, 2.6, 0.45)
			var pull := sin(t * 5.0) * Animal.during(t, 0.7, 2.1, 0.2)
			a.tilt("head", Vector3(0.34 * k + 0.07 * pull, 0.72 * k, 0))
			a.tilt("body", Vector3(0, 0.10 * k, 0))
			a.tilt("jaw", Vector3(0.10 * k, 0, 0))
			a.lids = 0.3 * k
		"gentle":  # Lets you see his good side, then the other one, which is also good.
			a.open_wings(0.0)
			a.breathe("body", 0.03)
			var k := Animal.during(t, 0.0, 3.8, 0.5)
			a.tilt("body", Vector3(-0.20 * k, 0.35 * k * sin(t * 1.7), 0))
			a.tilt("head", Vector3(-0.04 * k, 0.40 * k * sin(t * 1.7 + 0.3), 0.08 * k))
			a.lids = 0.35 * k
		"wary":
			a.usual(what, t)
			a.tilt("body", Vector3(-0.08, 0, 0))
			a.tilt("crest", Vector3(-0.30, 0, 0))
		"sleep":
			a.usual(what, t)
			a.tilt("crest", Vector3(0.3, 0, 0))
		_:
			a.usual(what, t)
			if what == "rest":
				var puff := Animal.during(fposmod(a.clock, 6.4), 1.0, 2.6, 0.5)
				a.swell("body", Vector3(1.0 + 0.05 * puff, 1.0 + 0.02 * puff, 1.0 + 0.06 * puff))
				a.tilt("head", Vector3(-0.10 * puff, 0, 0))
