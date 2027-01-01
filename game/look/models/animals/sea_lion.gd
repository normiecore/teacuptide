extends RefCounted
## A sea lion hauled out: chest up on two long front flippers, hind ones turned forward under it, small rolled ears. The fur seal
## is darker and thicker, with a pointed nose. "swim" is in the water, whose surface is y = 0; the rest are on land.

const KINDS := [
	{"id": "female", "name": "Silver-fawn", "scale": 0.97, "back": "989590", "belly": "f6e9cf", "crown": "9e9b95", "face": "a8a298", "muzzle": "d6c9b0", "line": 0.12, "bulk": 1.0},
	{"id": "male", "name": "Blond-maned male", "scale": 1.25, "back": "4b3930", "belly": "5a463a", "crown": "d8c294", "face": "3d302b", "muzzle": "453732", "line": -0.3, "bulk": 1.14},
	{"id": "fur_seal", "name": "Long-nosed fur seal", "scale": 0.95, "back": "5e5c5e", "belly": "857565", "crown": "646163", "face": "69645f", "muzzle": "6f6862", "line": -0.35, "bulk": 1.07},
	{"id": "pup", "name": "Dark pup", "scale": 0.60, "back": "4e3b34", "belly": "64503f", "crown": "8f7f6c", "face": "3f3230", "muzzle": "5a4a42", "line": -0.3, "bulk": 0.94},
]
const ABOUT := {"size": 1.25, "coat": "wet_skin", "speed": 0.75, "stride": 0.62, "gait": "walk", "reach": 0.7}
const LEATHER := Color("3b3536")
const CALM := -2.51  ## For kit.glow: without the clay specks, which would make a spotted seal of it.
const HIP := Vector3(0, 0.11, -0.33)
const NAPE := Vector3(0, 0.27, 0.13)


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var z: float = k.scale
	var bulk: float = k.bulk
	var back := Color(k.back)
	var belly := Color(k.belly)
	var crown := Color(k.crown)
	var face := Color(k.face)
	var muzzle := Color(k.muzzle)
	var line: float = k.line
	var male: bool = k.id == "male"
	var fur: bool = k.id == "fur_seal"
	var pup: bool = k.id == "pup"
	var m := a.kit
	var big := 1.17 if pup else 1.0  # A pup is mostly head.
	var at := func(list: Array) -> Array: return list.map(func(p: Vector3) -> Vector3: return p * z)
	var wide := func(list: Array, by := 1.0) -> Array: return list.map(func(r: Variant) -> Variant: return r * z * by)
	# One long smooth body from the hips to the top of the neck.
	a.joint("body", HIP * z)
	a.joint("neck", NAPE * z, "body")
	a.share("body", "neck", func(p: Vector3) -> float: return smoothstep(-0.07, 0.17, (p / z - NAPE).dot(Vector3(0, 0.74, 0.67))))
	m.glow = CALM
	a.loft(at.call([Vector3(0, 0.062, -0.475), Vector3(0, 0.094, -0.385), Vector3(0, 0.140, -0.225), Vector3(0, 0.190, -0.045), Vector3(0, 0.265, 0.125), Vector3(0, 0.395, 0.235), Vector3(0, 0.520, 0.285)]),
			wide.call([Vector2(0.034, 0.030), Vector2(0.082, 0.070), Vector2(0.140 * bulk, 0.124), Vector2(0.166 * bulk, 0.162), Vector2(0.150 * bulk, 0.150 * bulk), Vector2(0.104 * bulk, 0.108 * bulk), Vector2(0.081 * bulk, 0.086 * bulk)]),
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := belly.lerp(back, smoothstep(line - 0.42, line + 0.16, up + 0.05 * sin(v * 23.0)))
				if male or pup:  # The blond comes down the nape to the shoulders.
					c = c.lerp(crown, smoothstep(0.50, 0.80, v) * smoothstep(-0.30, 0.40, up + (v - 0.8) * 1.2) if male else 0.7 * smoothstep(0.7, 0.92, v) * smoothstep(-0.3, 0.4, up))
				return c.darkened(0.08 * smoothstep(0.4, 1.0, up) * (0.0 if male else 1.0) + 0.03 * sin(p.z * 37.0 / z + u * 25.0)), 16, 14)
	# A stub of a tail between the hind flippers.
	a.on("body")
	m.ball(Vector3(0, 0.055, -0.505) * z, Vector3(0.017, 0.014, 0.040) * z, back.darkened(0.1), 6, 4)
	# Head: long, low in the brow and blunt, or pointed for a fur seal.
	var skull := Vector3(0, 0.52, 0.29)
	a.joint("head", skull * z, "neck")
	m.glow = Figure.FACE
	var h := func(p: Vector3) -> Vector3: return (skull + (p - skull) * big) * z
	var path := [Vector3(0, 0.538, 0.250), Vector3(0, 0.556, 0.325), Vector3(0, 0.550, 0.398), Vector3(0, 0.538, 0.455), Vector3(0, 0.533, 0.495)]
	var size := [Vector2(0.070, 0.058), Vector3(0.086, 0.073, 0.078), Vector3(0.066, 0.052, 0.058), Vector3(0.052, 0.036, 0.043), Vector3(0.038, 0.025, 0.031)]
	if male:
		size = [Vector2(0.082, 0.070), Vector3(0.096, 0.084, 0.088), Vector3(0.076, 0.059, 0.069), Vector3(0.067, 0.049, 0.061), Vector3(0.054, 0.038, 0.049)]
	elif fur:
		path[3] = Vector3(0, 0.548, 0.462)
		path[4] = Vector3(0, 0.553, 0.524)
		size = [Vector2(0.074, 0.060), Vector3(0.088, 0.073, 0.082), Vector3(0.061, 0.047, 0.060), Vector3(0.038, 0.026, 0.036), Vector3(0.021, 0.015, 0.018)]
	elif pup:
		path = [Vector3(0, 0.538, 0.250), Vector3(0, 0.558, 0.320), Vector3(0, 0.551, 0.382), Vector3(0, 0.540, 0.425), Vector3(0, 0.536, 0.452)]
		size[1] = Vector3(0.090, 0.079, 0.080)
	a.loft(path.map(h), wide.call(size, big),
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := crown.lerp(face, smoothstep(0.28, 0.50, v)) if male or pup else back.lerp(face, smoothstep(0.1, 0.4, v))
				c = c.lerp(muzzle, smoothstep(0.60, 0.80, v))
				return c.lerp(belly if not male else face, smoothstep(line + 0.25, line - 0.25, up)), 16, 12)
	var end: Vector3 = path[4]
	var tip: float = size[4].x
	m.ball(h.call(end + Vector3(0, tip * 0.32, tip * 0.72)), Vector3(tip * 0.50, tip * 0.36, tip * 0.36) * z * big * (1.45 if fur else 1.0), Figure.DARK, 8, 5)
	# The line of the mouth, back to under the eye.
	var lip := []
	for i in 7:
		var x := i / 3.0 - 1.0
		var far := 1.0 - absf(x)
		var here: Vector3 = path[2].lerp(end, minf(far * 1.25, 1.0))
		var r: float = lerpf(size[2].x, tip, minf(far * 1.25, 1.0))
		lip.append(h.call(here + Vector3(signf(x) * r * (0.94 if absf(x) > 0.05 else 0.0), -r * lerpf(0.42, 0.34, far), tip * 0.86 * smoothstep(0.62, 1.0, far))))
	m.tube(lip, [0.003 * z, 0.0045 * z, 0.0045 * z, 0.0045 * z, 0.0045 * z, 0.0045 * z, 0.003 * z], face.darkened(0.45), 4, 8)
	m.glow = CALM
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var from: Vector3 = h.call(path[3].lerp(end, 0.55 - 0.2 * i) + Vector3(s * lerpf(size[3].x, tip, 0.5) * 0.92, -0.004 - 0.007 * (i % 2), 0))
			m.tube([from, from + Vector3(s * 0.034, -0.010 - 0.006 * i, -0.006) * z, from + Vector3(s * 0.058, -0.032 - 0.008 * i, -0.022) * z], [0.0022 * z, 0.0016 * z, 0.0006 * z], Color("e9dfcc"), 3, 2)
		# Small ears, rolled tight and laid back.
		var long := 1.35 if fur else 1.0
		var ear: Vector3 = h.call(Vector3(s * (0.092 if male else 0.083), 0.566, 0.300))
		m.tube([ear, ear + Vector3(s * 0.016, -0.004, -0.018) * z * long, ear + Vector3(s * 0.020, -0.018, -0.040) * z * long], [0.0115 * z, 0.0105 * z, 0.003 * z], (crown if male else back).darkened(0.22), 6, 4)
	a.eyes(h.call(Vector3(0.0665 if male else 0.0600, 0.577, 0.372 if not male else 0.368)), (0.0205 if not pup else 0.0225) * z, null, Vector3(0.74, 0.26, 0.62))
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		# Front flippers: an arm in the coat, then a long black blade laid out and back.
		a.joint("flip_" + side, Vector3(s * 0.115, 0.205, 0.120) * z, "body")
		a.loft(at.call([Vector3(s * 0.095, 0.225, 0.105), Vector3(s * 0.155, 0.115, 0.135), Vector3(s * 0.190, 0.036, 0.140), Vector3(s * 0.275, 0.019, 0.095), Vector3(s * 0.365, 0.013, -0.005)]),
				wide.call([Vector2(0.075, 0.050), Vector2(0.062, 0.038), Vector2(0.058, 0.021), Vector2(0.054, 0.011), Vector2(0.022, 0.006)]),
				func(_u: float, v: float, _p: Vector3) -> Color: return back.lerp(LEATHER, smoothstep(0.34, 0.50, v)), 8, 9, Vector3.BACK, 0.6)
		# Hind ones: a short leg back to the heel, and a webbed foot turned forward and out.
		a.joint("hind_" + side, Vector3(s * 0.060, 0.085, -0.375) * z, "body")
		a.loft(at.call([Vector3(s * 0.052, 0.088, -0.365), Vector3(s * 0.078, 0.060, -0.430), Vector3(s * 0.096, 0.030, -0.480)]), wide.call([Vector2(0.042, 0.044), Vector2(0.034, 0.034), Vector2(0.026, 0.022)]), back.darkened(0.06), 6, 3, Vector3.RIGHT, 0.7)
		var heel := Vector3(s * 0.098, 0.026, -0.485)
		a.joint("foot_" + side, heel * z, "hind_" + side)
		var out := Vector3(s * 0.52, 0, 0.85).normalized()
		var across := Vector3(out.z, 0, -out.x)
		m.surf(12, 5, func(u: float, v: float) -> Vector3:
			var x := cos(u * TAU)
			var toe := absf(sin((x * 0.5 + 0.5) * PI * 2.5))
			var long := 0.235 * (0.80 + 0.20 * x * x) * lerpf(1.0, 0.90 + 0.10 * toe, v)
			var w := lerpf(0.024, 0.066, sqrt(v))
			var thick := lerpf(0.020, 0.004, v) * (0.02 if v > 0.99 else 1.0)
			return (heel + out * (v * long - 0.012) + across * x * w + Vector3(0, -0.012 * v + sin(u * TAU) * thick, 0)) * z,
			func(u: float, v: float, _p: Vector3) -> Color: return back.lerp(LEATHER, smoothstep(0.0, 0.35, v)).lightened(0.10 * absf(sin((cos(u * TAU) * 0.5 + 0.5) * PI * 2.5)) * v), true)


static func act(a: Animal, what: String, t: float) -> void:
	var z: float = KINDS[a.kind].scale
	match what:
		"go", "run":  # Throws its chest up and forward onto both front flippers, then hitches its hips up after it.
			var k := fposmod(a.way / (ABOUT.stride * z), 1.0)
			var much := clampf(a.pace * 3.0, 0.0, 1.0)
			var reach := Animal.arc(clampf(k / 0.45, 0.0, 1.0)) * much
			var hitch := Animal.arc(clampf((k - 0.45) / 0.55, 0.0, 1.0)) * much
			var swing := (lerpf(0.36, -0.42, smoothstep(0.0, 0.45, k)) if k < 0.45 else lerpf(-0.42, 0.36, (k - 0.45) / 0.55)) * much
			a.tilt("body", Vector3(-0.23 * reach + 0.16 * hitch, 0, 0))
			a.slide("body", Vector3(0, 0.055 * hitch + 0.01 * reach, 0) * z)
			a.tilt("neck", Vector3(0.32 * reach - 0.24 * hitch, 0, 0))
			a.tilt("head", Vector3(-0.05 * reach + 0.10 * hitch, 0, 0))
			for side: String in ["l", "r"]:
				a.tilt("flip_" + side, Vector3(swing + 0.10 * reach - 0.10 * hitch, 0, 0))
				a.tilt("hind_" + side, Vector3(0.23 * reach - 0.13 * hitch, 0, 0))
		"swim":  # Strokes with the front flippers like wings, then glides; the hind ones only trail.
			var beat := fposmod(a.clock * 0.42, 1.0)
			var stroke := sin(smoothstep(0.0, 0.62, beat) * TAU)
			a.slide("all", Vector3(0, -0.29 + 0.030 * sin(a.clock * 1.7), 0) * z)
			a.tilt("all", Vector3(0.05 * cos(a.clock * 1.7), 0, 0.05 * sin(a.clock * 0.8)))
			a.tilt("body", Vector3(0.06, 0, 0))
			a.tilt("neck", Vector3(0.42, 0, 0))
			a.tilt("head", Vector3(-0.42, 0, 0))
			a.glance("head", 0.30, 3.0, 0.05)
			for s: float in [-1.0, 1.0]:
				var side := "l" if s < 0.0 else "r"
				a.tilt("flip_" + side, Vector3(0.35, 0.0, s * (0.55 + 0.42 * stroke)))
				a.tilt("hind_" + side, Vector3(0.10 + 0.08 * sin(a.clock * 1.7 - 1.0), 0, 0))
				a.tilt("foot_" + side, Vector3(0, s * 2.45, 0))
		"habit":  # Brings a hind flipper up to its bent neck and scratches, eyes shut.
			a.breathe()
			var k := Animal.during(fposmod(t, 6.0), 0.2, 5.7, 0.8)
			var rub := sin(t * 17.0) * k * smoothstep(1.0, 1.3, fposmod(t, 6.0)) * (1.0 if fposmod(t, 2.2) < 1.6 else 0.0)
			a.shut = k > 0.7
			a.tilt("neck", Vector3(-0.38, 0.45, -0.72) * k)
			a.tilt("head", Vector3(0.42, -0.25, -0.15) * k + Vector3(0, 0, 0.02 * rub))
			a.slide("hind_r", Vector3(0.026, 0.115, 0.225) * k * z)
			a.tilt("hind_r", Vector3(1.02 + 0.10 * rub, -2.95, 0) * k)
			a.tilt("foot_r", Vector3(0, 2.6, 0) * k)
		"gentle":  # Flops right over and looks at you upside down.
			a.breathe()
			var k := Animal.during(t, 0.0, 3.7, 0.9)
			_over(a, k, z)
			a.tilt("head", Vector3(0, 0, 0.16 * sin(t * 2.0)) * k)
			a.tilt("flip_r", Vector3(0, 0, 0.18 * sin(t * 4.0)) * k * smoothstep(1.0, 1.5, t))
		"sleep":  # Flat out, chin on the ground.
			a.shut = true
			a.breathe("body", 0.022, 0.20)
			a.tilt("body", Vector3(0.13, 0, 0))
			a.tilt("neck", Vector3(0.86, 0.10, 0))
			a.tilt("head", Vector3(-0.60, 0.12, 0.10))
			for flip: String in ["flip_l", "flip_r"]:  # They stay on the ground as the chest comes down.
				a.slide(flip, Vector3(0, 0.060, 0) * z)
				a.tilt(flip, Vector3(-0.13, 0, 0))
		"wary":
			a.usual(what, t)
			a.tilt("neck", Vector3(-0.14, 0, 0))
		_:  # Chest up, nose in the air, looking about.
			a.breathe("body", 0.014, 0.28)
			a.glance("neck", 0.25, 3.4, 0.06)
			a.glance("head", 0.50, 3.4, 0.10)
			a.tilt("head", Vector3(-0.10, 0, 0))
			a.watch("head", 0.6 * a.ease_)


static func _over(a: Animal, k: float, z: float) -> void:
	a.tilt("all", Vector3(-0.42 * k, 0, PI * k))
	a.slide("all", Vector3(0, 0.30 * k + 0.10 * sin(k * PI), 0) * z)
	a.tilt("neck", Vector3(0.45, 0, 0) * k)
	a.tilt("head", Vector3(-0.75, 0, 0) * k)
	for s: float in [-1.0, 1.0]:
		a.tilt("flip_l" if s < 0.0 else "flip_r", Vector3(0, 0, s * -0.30) * k)
