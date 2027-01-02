extends RefCounted
## A platypus: a low, flat, furry oblong with a soft grey paddle of a bill at one end and a furry paddle of a tail at the other.
## Its eyes are tiny and sit right behind the bill. "swim", "habit" and "gentle" are in the water, whose surface is y = 0;
## the rest are on the bank. The web of a front foot is only spread in the water.

const KINDS := [
	{"id": "brown", "name": "Dark brown", "back": "57453a", "belly": "d3cdc0", "spot": "e3d8bd", "tail": "493a32", "tip": "3d302b", "bill": "565c63", "skin": "2e2a2f"},
	{"id": "red", "name": "Reddish", "back": "735444", "belly": "cbb08f", "spot": "e6c998", "tail": "644839", "tip": "523528", "bill": "50565d", "skin": "2e2a2f"},
	{"id": "northern", "name": "Small northern", "back": "6e5848", "belly": "ddd0b6", "spot": "ebdfc4", "tail": "5f4b3e", "tip": "4f3e35", "bill": "6b7278", "skin": "3d3738", "whole": 0.80},
	{"id": "white", "name": "White", "back": "fbf6ec", "belly": "f4eee0", "spot": "f4efe4", "tail": "f6f0e4", "tip": "5a473b", "bill": "52585f", "skin": "39343a"},
]
const ABOUT := {"size": 0.48, "coat": "fur", "speed": 0.30, "stride": 0.15, "gait": "walk", "swims": false, "reach": 0.4}
const WATER := -0.053  ## How far down it floats.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var back := Color(k.back)
	var belly := Color(k.belly)
	var bill := Color(k.bill)
	var skin := Color(k.skin)
	var m := a.kit
	var coat := func(u: float, v: float, p: Vector3) -> Color:
		var up := Figure.up_of(u)
		return belly.lerp(back, smoothstep(-0.52, -0.10, up - 0.16 * smoothstep(0.55, 0.75, v))).darkened((0.12 if k.id != "white" else 0.0) * smoothstep(0.5, 1.0, up) + 0.03 * sin(p.z * 90.0 + u * 40.0))
	# Body and head in one, highest a little behind the middle. There is no neck to speak of.
	a.joint("body", Vector3(0, 0.0410, -0.02))
	a.joint("head", Vector3(0, 0.0410, 0.092), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.065, 0.125, p.z))
	m.glow = lerpf(-2.0, Figure.FACE, 0.5)  # Between -1.5 and 0 it would shine blue at night.
	a.loft([Vector3(0, 0.0350, -0.128), Vector3(0, 0.0410, -0.080), Vector3(0, 0.0440, -0.020), Vector3(0, 0.0420, 0.045), Vector3(0, 0.0390, 0.100), Vector3(0, 0.0370, 0.140), Vector3(0, 0.0340, 0.172)],
			[Vector3(0.044, 0.026, 0.022), Vector3(0.064, 0.045, 0.033), Vector3(0.069, 0.050, 0.036), Vector3(0.060, 0.043, 0.034), Vector3(0.046, 0.033, 0.029), Vector3(0.043, 0.028, 0.026), Vector3(0.029, 0.017, 0.018)], coat, 14, 16)
	a.on("head")
	m.glow = Figure.FACE
	# The bill: soft and flat, broadest beyond the middle, with a flap that lies back over the forehead.
	m.ball(Vector3(0, 0.0365, 0.177), Vector3(0.0315, 0.0190, 0.0095), bill.darkened(0.04), 12, 5)
	_paddle(a, Vector3(0, 0.0345, 0.170), 0.078, 0.0345, 0.0078, bill)
	_paddle(a, Vector3(0, 0.0255, 0.168), 0.062, 0.0255, 0.0050, Color("c6a693"), 10, 6)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.0062, 0.0412, 0.222), Vector3(0.0020, 0.0012, 0.0026), bill.darkened(0.6), 5, 3)
		m.ball(Vector3(s * 0.0350, 0.0455, 0.1565), Vector3(0.0055, 0.0048, 0.0068), Color(k.spot), 6, 4)
	for s: float in [-1.0, 1.0]:
		a.joint("cheek_l" if s < 0 else "cheek_r", Vector3(s * 0.026, 0.0310, 0.135), "head")
		m.ball(Vector3(s * 0.028, 0.0320, 0.137), Vector3(0.0130, 0.0130, 0.020), back.lerp(belly, 0.12), 7, 4)
	m.glow = 0.0
	a.on("head")
	a.eyes(Vector3(0.0238, 0.0532, 0.1555), 0.0070, null, Vector3(0.62, 0.45, 0.64))
	# Legs that come out sideways, as a lizard's do.
	for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		var s := -1.0 if leg.ends_with("l") else 1.0
		var front := leg[4] == "f"
		var fur := back.darkened(0.10)
		if front:
			a.joint(leg, Vector3(s * 0.046, 0.042, 0.066), "body")
			a.loft([Vector3(s * 0.036, 0.042, 0.064), Vector3(s * 0.068, 0.033, 0.070), Vector3(s * 0.082, 0.014, 0.082)], [0.021, 0.0155, 0.011], fur, 6, 4, Vector3.BACK)
			_foot(a, Vector3(s * 0.085, 0.0085, 0.092), Vector3(s * 0.40, 0, 0.92).normalized(), 0.017, 0.019, 0.016, skin)
			a.joint("web_l" if s < 0 else "web_r", Vector3(s * 0.078, 0.014, 0.084), leg)
			var d := Vector3(s * 0.88, 0, 0.47)
			a.sheet(10, 1, func(u: float, v: float) -> Vector3:
				var turn := (u - 0.5) * 2.5
				var r := v * (0.050 + 0.0045 * absf(cos(u * PI * 5.0)))
				return Vector3(s * 0.076, 0.016 - 0.010 * v * v, 0.080) + (d * cos(turn) + Vector3(-d.z, 0, d.x) * sin(turn)) * r,
				func(u: float, v: float, _p: Vector3) -> Color: return skin.lightened(0.12 * v))
		else:
			a.joint(leg, Vector3(s * 0.044, 0.040, -0.085), "body")
			a.loft([Vector3(s * 0.034, 0.042, -0.082), Vector3(s * 0.066, 0.032, -0.092), Vector3(s * 0.078, 0.014, -0.098)], [0.024, 0.0165, 0.0105], fur, 6, 4, Vector3.BACK)
			_foot(a, Vector3(s * 0.088, 0.0085, -0.106), Vector3(s * 0.84, 0, -0.54).normalized(), 0.013, 0.022, 0.017, skin)
	# A flat furry tail, not a beaver's.
	var tail := [Vector3(0, 0.0340, -0.112), Vector3(0, 0.0270, -0.165), Vector3(0, 0.0204, -0.236)]
	a.bend("tail", tail, "body")
	var top := Color(k.tail)
	var tip := Color(k.tip)
	a.loft([Vector3(0, 0.0340, -0.105), Vector3(0, 0.0300, -0.145), Vector3(0, 0.0274, -0.188), Vector3(0, 0.0214, -0.220), Vector3(0, 0.0184, -0.238)],
			[Vector2(0.036, 0.023), Vector2(0.039, 0.016), Vector2(0.044, 0.011), Vector2(0.037, 0.008), Vector2(0.017, 0.005)],
			func(u: float, v: float, _p: Vector3) -> Color:
				return back.lerp(top, smoothstep(0.05, 0.3, v)).lerp(tip, smoothstep(0.55, 0.9, v)).lerp(belly, 0.45 * smoothstep(-0.2, -0.8, Figure.up_of(u))), 10, 8)


## A flat rounded blade pointing forwards: one half of the bill.
static func _paddle(a: Animal, from: Vector3, long: float, wide: float, thick: float, color: Color, nu := 14, nv := 8) -> void:
	a.kit.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var t := sin(v * PI * 0.5)
		var w := lerpf(0.72, 1.0, smoothstep(0.0, 0.62, t)) * sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, t - 0.55) / 0.45, 2.4)))
		var c := cos(u * TAU)
		var lift := -0.003 * sin(t * PI) + 0.003 * t
		return from + Vector3(c * wide * w, sin(u * TAU) * thick * lerpf(1.0, 0.55, t) * sqrt(maxf(w, 0.0)) * (1.0 if v < 1.0 else 0.0) + lift - 0.0035 * c * c * w, t * long),
		func(u: float, v: float, _p: Vector3) -> Color: return color.lightened(0.10 * smoothstep(0.0, 1.0, sin(u * TAU)) * v), true)


static func _foot(a: Animal, at: Vector3, d: Vector3, wide: float, long: float, claw: float, skin: Color) -> void:
	var across := Vector3(d.z, 0, -d.x)
	a.loft([at - d * long * 0.6, at + d * long * 0.7], [Vector2(wide * 0.8, 0.0085), Vector2(wide, 0.0065)], skin, 7, 1, across, 1.0)
	for i in 4:
		var out := across * (i - 1.5) * wide * 0.5
		var root := at + d * long * 0.9 + out
		a.kit.tube([root, root + (d + out * 9.0) * claw + Vector3(0, -0.006, 0)], [0.0036, 0.0010], Color("a8977f"), 3, 1)


static func act(a: Animal, what: String, t: float) -> void:
	var whole: float = KINDS[a.kind].get("whole", 1.0)
	a.swell("all", Vector3.ONE * whole)
	var wet := what in ["swim", "habit", "gentle"]
	for web: String in ["web_l", "web_r"]:
		a.swell(web, Vector3.ONE * (1.0 if wet else 0.12))
	match what:
		"go", "run":  # Low, one foot at a time, swaying, with its belly just clear.
			var k := a.way / (float(ABOUT.stride) * whole)
			_steps(a, k, 1.0)
			var side := sin(k * TAU)
			a.tilt("body", Vector3(0, 0.08 * side, 0.05 * side))
			a.slide("body", Vector3(0, 0.003, 0))
			a.tilt("head", Vector3(0.03 * sin(k * TAU * 2.0), -0.13 * side, 0))
			a.curl("tail", Vector3(0, -0.22 * side, 0))
		"swim":
			_float(a)
			_stroke(a, 1.0, 1.25)
		"habit":  # Floats and chews what it brought up, then arches and slips under. Its back is the last to go.
			var s := fposmod(t, 8.0)
			var chew := Animal.during(s, 0.2, 4.2, 0.4)
			var arch := Animal.during(s, 4.3, 6.4, 0.7)
			var under := smoothstep(4.9, 5.8, s) * (1.0 - smoothstep(6.7, 7.7, s))
			_float(a)
			_stroke(a, 0.35 + 0.65 * maxf(arch, under), 0.7)
			for i in 2:  # One cheek, then the other.
				a.swell("cheek_l" if i == 0 else "cheek_r", Vector3.ONE * (1.0 + chew * (0.30 + 0.22 * sin(a.clock * 12.0 + i * PI))))
			a.tilt("head", Vector3(-0.10 * chew + 0.03 * chew * sin(a.clock * 12.0), 0.05 * chew * sin(a.clock * 6.0), 0))
			a.tilt("all", Vector3(0.95 * smoothstep(4.5, 5.6, s) * (1.0 - smoothstep(5.8, 6.5, s)) - 0.30 * Animal.during(s, 6.5, 7.8, 0.5), 0, 0))
			a.slide("all", Vector3(0, 0.030 * Animal.during(s, 4.2, 5.4, 0.5) - 0.17 * under, 0) * whole)
			a.tilt("head", Vector3(0.55 * arch, 0, 0))
			a.curl("tail", Vector3(0.7 * arch, 0, 0))
		"gentle":  # Rolls a little on the water and combs its side with a hind foot, taking its time.
			var k := Animal.during(t, 0.0, 3.6, 0.6)
			var comb := sin(t * 13.0) * smoothstep(0.6, 1.0, t)
			_float(a)
			_stroke(a, 0.25 * (1.0 - k), 0.6)
			a.slide("all", Vector3(0, 0.012 * k, 0))
			a.tilt("body", Vector3(0, 0, (0.62 + 0.03 * comb) * k))
			a.tilt("leg_br", Vector3(0, (-1.55 + 0.22 * comb) * k, 0.55 * k))
			a.tilt("head", Vector3(-0.08, 0.30, -0.30) * k)
			a.curl("tail", Vector3(0, -0.35 * k, 0))
		"sleep":  # Curled round, nose towards its tail.
			a.shut = true
			a.breathe("body", 0.03, 0.2)
			a.slide("body", Vector3(0, -0.012, 0))
			a.tilt("head", Vector3(0.10, 0.75, 0))
			a.curl("tail", Vector3(0, -1.5, 0))
			for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
				a.slide(leg, Vector3(-0.020 if leg.ends_with("r") else 0.020, 0.012, 0))
		_:
			a.breathe("body", 0.02, 0.5)
			a.glance("head", 0.45, 2.6, 0.08)
			a.watch("head", (0.6 if what == "wary" else 0.35 * a.ease_), 0.6)
			a.curl("tail", Vector3(0, 0.25 * a.chance(floorf(a.clock * 0.4)), 0))


## Lying on the water, hind feet trailing.
static func _float(a: Animal) -> void:
	a.slide("all", Vector3(0, WATER * float(KINDS[a.kind].get("whole", 1.0)) + 0.0025 * sin(a.clock * 2.1), 0))
	a.tilt("body", Vector3(-0.065, 0, 0.03 * sin(a.clock * 1.4)))
	a.tilt("head", Vector3(-0.10, 0, 0))
	a.curl("tail", Vector3(-0.16, 0.08 * sin(a.clock * 1.1), 0))
	a.tilt("leg_bl", Vector3(0, -0.85, 0))
	a.tilt("leg_br", Vector3(0, 0.85, 0))


## The front feet row, one and then the other: spread and slow on the way back, closed and quick on the way forward.
static func _stroke(a: Animal, much: float, rate: float) -> void:
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var k := fposmod(a.clock * rate + i * 0.5, 1.0)
		var pull := k < 0.55
		var reach := lerpf(1.0, -1.0, smoothstep(0.0, 1.0, k / 0.55)) if pull else lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, (k - 0.55) / 0.45))
		var up := 0.0 if pull else sin((k - 0.55) / 0.45 * PI)
		a.tilt("leg_fl" if i == 0 else "leg_fr", Vector3(0, -s * (0.80 * reach + 0.05) * much, s * (0.20 + 0.45 * up) * much))
		a.swell("web_l" if i == 0 else "web_r", Vector3.ONE * (1.0 - 0.40 * up * much))
		if s > 0.0:
			a.tilt("body", Vector3(0, 0.035 * reach * much, 0))


## Feet that swing round level with the ground, one at a time. `k` counts strides.
static func _steps(a: Animal, k: float, much: float) -> void:
	for leg: String in Animal.FOUR:
		var s := -1.0 if leg.ends_with("l") else 1.0
		var at := fposmod(k + float(Animal.FOUR[leg]), 1.0)
		var down := at < 0.62
		var reach := lerpf(1.0, -1.0, at / 0.62) if down else lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, (at - 0.62) / 0.38))
		var up := 0.0 if down else sin((at - 0.62) / 0.38 * PI)
		a.tilt(leg, Vector3(0, -s * 0.42 * reach * much, s * 0.32 * up * much))
