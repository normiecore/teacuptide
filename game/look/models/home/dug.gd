extends RefCounted
## Old furniture that Doris has dug up (core/shop.gd): older shapes than what the player makes, with more curves and more
## paint. See FurnitureModels for what these constants mean.

const Indoors := preload("res://look/models/home/indoors.gd")

const HEIGHT := {"hoop_chair": 1.02, "painted_drawers": 0.90, "frilled_lamp": 1.44, "frilled_lamp_off": 1.44, "oval_mirror": 1.50, "button_couch": 1.02, "shell_wardrobe": 1.98, "letter_desk": 1.20}
const SEATS := {"hoop_chair": [[Vector3(0, 0.25, 0.08), 0.0, "sit"]], "button_couch": [[Vector3(-0.30, 0.262, 0.13), 0.0, "sit"], [Vector3(0.42, 0.262, 0.13), 0.0, "sit"]]}
const LAMPS := {"frilled_lamp": [Vector3(0, 1.12, 0), 1.0]}
const UNDER := {"hoop_chair": [0.36, 0.36, 0.70], "painted_drawers": [0.48, 0.34, 0.80], "frilled_lamp": [0.28, 0.28, 0.75], "oval_mirror": [0.40, 0.32, 0.72], "button_couch": [1.0, 0.46, 0.80], "shell_wardrobe": [0.50, 0.36, 0.85], "letter_desk": [0.50, 0.38, 0.78]}
const TOUCH := {"hoop_chair": [Vector3(0, 0.45, 0), Vector3(0, 0.80, -0.18)], "frilled_lamp": [Vector3(0, 1.15, 0), Vector3(0, 0.5, 0)], "oval_mirror": [Vector3(0, 0.95, 0), Vector3(0, 0.45, 0)],
	"button_couch": [Vector3(-0.55, 0.5, 0), Vector3(0.55, 0.45, 0), Vector3(0, 0.4, 0)], "shell_wardrobe": [Vector3(0, 0.4, 0), Vector3(0, 1.0, 0), Vector3(0, 1.55, 0)], "letter_desk": [Vector3(0, 0.45, 0), Vector3(0, 0.95, 0)]}
const PAINT := {"hoop_chair": HomeKit.GOLD, "painted_drawers": HomeKit.SEA, "frilled_lamp": HomeKit.CORAL, "frilled_lamp_off": HomeKit.CORAL, "oval_mirror": HomeKit.PLUM, "button_couch": HomeKit.PLUM, "shell_wardrobe": HomeKit.SEA, "letter_desk": HomeKit.CORAL}
const MATTER := {"hoop_chair": "wood", "painted_drawers": "wood", "frilled_lamp": "wood", "oval_mirror": "wood", "button_couch": "cloth", "shell_wardrobe": "wood", "letter_desk": "wood"}


## A box by the middle of its foot.
static func _block(m: MeshKit, foot: Vector3, size: Vector3, color: Color) -> void:
	m.box(foot + Vector3(0, size.y * 0.5, 0), size, color, Vector3.ZERO, minf(0.012, minf(size.x, minf(size.y, size.z)) * 0.3))


## A round back bent out of one piece, with spindles in it.
static func _hoop_chair(m: MeshKit) -> void:
	var c: Color = PAINT.hoop_chair
	m.stuff = "wood"
	m.part(1, "post")
	for a: Array in [[-0.2, 0.18], [0.2, 0.18], [-0.18, -0.18], [0.18, -0.18]]:
		m.tube([Vector3(a[0] * 1.15, 0, a[1] * 1.15), Vector3(a[0] * 1.08, 0.18, a[1] * 1.08), Vector3(a[0], 0.40, a[1])], [0.020, 0.032, 0.024], m.vary(c, 0.04), 8, 5)
	m.stick(Vector3(-0.215, 0.17, 0.19), Vector3(0.215, 0.17, 0.19), 0.014, c.darkened(0.10), 6)
	m.part(2, "lay")
	HomeKit.turned(m, Vector3(0, 0.38, 0), [[0, 0.0], [0, 0.25], [0.02, 0.275], [0.045, 0.265], [0.05, 0.22], [0.05, 0.0]], c, 22)
	m.part(3, "post")
	m.tube([Vector3(-0.21, 0.41, -0.15), Vector3(-0.26, 0.64, -0.21), Vector3(-0.20, 0.88, -0.25), Vector3(0, 0.99, -0.265), Vector3(0.20, 0.88, -0.25), Vector3(0.26, 0.64, -0.21), Vector3(0.21, 0.41, -0.15)], [0.026, 0.028, 0.030, 0.034, 0.030, 0.028, 0.026], c, 8, 22)
	for i in 5:
		var x := -0.14 + i * 0.07
		m.tube([Vector3(x * 0.9, 0.42, -0.20), Vector3(x, 0.60, -0.215), Vector3(x * 1.1, 0.965 - absf(x) * 0.62, -0.26)], [0.011, 0.018, 0.010], c.lightened(0.06), 6, 5)
	m.stuff = "cloth"
	m.part(4, "hang")
	HomeKit.cushion(m, Vector3(0, 0.425, 0.01), Vector3(0.40, 0.075, 0.38), HomeKit.SEA, HomeKit.CREAM)
	m.stuff = ""


## On bun feet, with the paint worn off the edges and the middle drawer left open on a scarf.
static func _painted_drawers(m: MeshKit) -> void:
	var paint: Color = PAINT.painted_drawers
	m.stuff = "wood"
	m.part(1, "set")
	for x: float in [-0.31, 0.31]:
		for z: float in [-0.13, 0.13]:
			m.ball(Vector3(x, 0.055, z), Vector3(0.065, 0.058, 0.065), HomeKit.DARK_WOOD, 9, 6)
	m.part(2, "lay")
	_block(m, Vector3(0, 0.10, 0), Vector3(0.78, 0.71, 0.40), paint)
	for x: float in [-0.392, 0.392]:
		for y: float in [0.16, 0.48]:
			_block(m, Vector3(x, y, 0), Vector3(0.016, 0.28, 0.30), paint.lightened(0.05))
	m.part(3, "lay")
	var fronts := [HomeKit.CREAM, HomeKit.CORAL, HomeKit.CREAM]
	for i in 3:
		var y := 0.135 + i * 0.222
		var out := 0.15 if i == 1 else 0.0
		if out > 0.0:
			m.box(Vector3(0, y + 0.08, 0.20 + out * 0.5), Vector3(0.60, 0.13, out), HomeKit.PALE_WOOD, Vector3.ZERO, 0.004)
		_block(m, Vector3(0, y, 0.205 + out), Vector3(0.68, 0.195, 0.036), fronts[i])
		for x: float in [-0.17, 0.17]:
			m.ball(Vector3(x, y + 0.10, 0.232 + out), 0.026, HomeKit.BRASS, 8, 6)
		for s: float in [-1.0, 1.0]:  # A painted sprig between the knobs.
			m.ball(Vector3(s * 0.035, y + 0.10, 0.225 + out), Vector3(0.032, 0.013, 0.005), HomeKit.LEAF, 6, 4)
		m.ball(Vector3(0, y + 0.10, 0.227 + out), Vector3(0.017, 0.017, 0.007), HomeKit.GOLD, 7, 4)
	m.part(4, "lay")
	m.box(Vector3(0, 0.81, 0.012), Vector3(0.88, 0.055, 0.48), HomeKit.WOOD, Vector3.ZERO, 0.012)
	m.stuff = "cloth"
	m.part(5, "hang")
	m.tube([Vector3(0.12, 0.52, 0.27), Vector3(0.13, 0.575, 0.36), Vector3(0.14, 0.52, 0.405), Vector3(0.145, 0.37, 0.40)], [0.055, 0.060, 0.050, 0.062], HomeKit.PLUM, 8, 7)
	m.stuff = ""


static func _frilled_lamp(m: MeshKit) -> void:
	_lamp(m, true)


static func _frilled_lamp_off(m: MeshKit) -> void:
	_lamp(m, false)


## Turned brass under a shade like a skirt, with a fringe.
static func _lamp(m: MeshKit, lit: bool) -> void:
	m.part(1, "set")
	HomeKit.turned(m, Vector3.ZERO, [[0, 0], [0, 0.20], [0.03, 0.21], [0.06, 0.15], [0.09, 0.05], [0.15, 0.035]], HomeKit.BRASS, 18)
	m.part(2, "post")
	HomeKit.turned(m, Vector3.ZERO, [[0.14, 0.030], [0.42, 0.024], [0.46, 0.050], [0.51, 0.055], [0.56, 0.024], [0.92, 0.021], [0.95, 0.040], [0.98, 0.021], [1.34, 0.014]], HomeKit.BRASS, 12)
	m.part(3, "light")
	var shade: Color = PAINT.frilled_lamp
	for inner in 2:
		m.glow = (0.55 if inner == 0 else 1.0) if lit else 0.0
		m.surf(36, 6, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var fold := 1.0 + 0.055 * cos(a * 9.0) * pow(1.0 - v, 1.5)
			var r := (lerpf(0.30, 0.10, pow(v, 0.62)) + 0.03 * pow(1.0 - v, 6.0)) * fold - 0.008 * inner
			return Vector3(cos(a) * r, 1.03 + 0.32 * v + 0.018 * cos(a * 9.0) * (1.0 - v), sin(a) * r), func(_u: float, v: float, _p: Vector3) -> Color:
				if inner == 1:
					return Color("fff0c0") if lit else Color("d8c49a")
				return HomeKit.CREAM if v < 0.08 else shade, true, inner == 0)
	m.glow = 0.0
	m.part(4, "hang")
	for i in 18:
		var a := i * TAU / 18.0 + 0.17
		var r := 0.325 * (1.0 + 0.055 * cos(a * 9.0))
		m.ball(Vector3(cos(a) * r, 1.005 + 0.018 * cos(a * 9.0), sin(a) * r), Vector3(0.015, 0.026, 0.015), HomeKit.GOLD, 5, 4)
	HomeKit.turned(m, Vector3(0, 1.345, 0), [[0.0, 0.0], [0.0, 0.10], [0.02, 0.095], [0.035, 0.030], [0.07, 0.035], [0.095, 0.0]], HomeKit.BRASS, 12)


## It leans back on a leg of its own, as an easel does.
static func _oval_mirror(m: MeshKit) -> void:
	var c: Color = PAINT.oval_mirror
	var lean := Basis(Vector3.RIGHT, -0.13)
	var mid := Vector3(0, 0.90, 0.0)
	m.stuff = "wood"
	m.part(1, "post")
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.30, 0.0, 0.17), Vector3(s * 0.25, 0.22, 0.12), Vector3(s * 0.20, 0.44, 0.055)], [0.024, 0.032, 0.028], c, 8, 5)
	m.tube([Vector3(0, 0.0, -0.30), Vector3(0, 0.60, -0.10), Vector3(0, 1.05, -0.06)], [0.024, 0.028, 0.020], c.darkened(0.15), 7, 4)
	m.part(2, "set")
	m.tube(range(33).map(func(i: int) -> Vector3: return mid + lean * Vector3(cos(i * TAU / 32.0) * 0.30, sin(i * TAU / 32.0) * 0.50, 0)), range(33).map(func(i: int) -> float: return 0.040 + 0.006 * cos(i * TAU / 4.0)), c, 7, 32)
	m.stuff = ""
	m.part(3, "set")
	m.surf(28, 2, func(u: float, v: float) -> Vector3:
		return mid + lean * Vector3(cos(u * TAU) * 0.285 * (1.0 - v), sin(u * TAU) * 0.485 * (1.0 - v), 0.006), func(_u: float, _v: float, p: Vector3) -> Color:
			return Color("cfe4e6").lerp(Color("f4fbf8"), smoothstep(-0.12, 0.12, sin((p.x + p.y) * 7.0) * 0.12)))
	m.surf(28, 2, func(u: float, v: float) -> Vector3:
		return mid + lean * Vector3(-cos(u * TAU) * 0.285 * (1.0 - v), sin(u * TAU) * 0.485 * (1.0 - v), -0.012), c.darkened(0.25))
	m.part(4, "hang")  # Three flowers carved on top, and gilt.
	for i in 3:
		var a := PI * 0.5 + (i - 1) * 0.32
		var at := mid + lean * Vector3(cos(a) * 0.30, sin(a) * 0.51, 0.045)
		for k in 5:
			m.ball(at + lean * Vector3(cos(k * TAU / 5.0) * 0.026, sin(k * TAU / 5.0) * 0.026, 0), Vector3(0.021, 0.021, 0.011), HomeKit.GOLD, 6, 4)
		m.ball(at + lean * Vector3(0, 0, 0.010), 0.014, HomeKit.CREAM, 6, 4)


## One end is higher than the other, and the velvet is held down with buttons.
static func _button_couch(m: MeshKit) -> void:
	var cloth: Color = PAINT.button_couch
	m.stuff = "wood"
	m.part(1, "post")
	for x: float in [-0.78, 0.78]:
		for z: float in [-0.25, 0.27]:
			m.tube([Vector3(x * 1.05, 0.0, z * 1.08), Vector3(x * 1.01, 0.05, z), Vector3(x, 0.15, z)], [0.022, 0.026, 0.045], HomeKit.BRASS, 8, 4)
	m.stuff = "cloth"
	m.part(2, "shape")
	Indoors._loaf(m, Vector3(0, 0.12, 0.02), Vector3(1.84, 0.13, 0.80), HomeKit.DARK_WOOD, 9.0, 24, 5)
	Indoors._loaf(m, Vector3(0.04, 0.22, 0.05), Vector3(1.72, 0.23, 0.74), cloth.lightened(0.08), 7.0, 26, 7)
	m.part(3, "shape")  # The back, high at the left and running down to nothing at the right.
	var top := func(x: float) -> float: return lerpf(1.0, 0.52, smoothstep(-0.55, 0.75, x))
	m.surf(14, 30, func(u: float, v: float) -> Vector3:
		var x := lerpf(-0.90, 0.78, v)
		var a := u * TAU
		var tall: float = top.call(x) - 0.24
		var close := sqrt(maxf(0.0, 1.0 - pow(absf(v * 2.0 - 1.0), 12.0)))
		return Vector3(x, 0.24 + tall * (0.5 + 0.5 * signf(sin(a)) * pow(absf(sin(a)), 0.55) * close), -0.29 - 0.05 * (0.5 + 0.5 * sin(a)) + cos(a) * 0.095 * close), cloth, true)
	m.part(4, "shape")  # The rolled end.
	m.surf(16, 10, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var close := sqrt(maxf(0.0, 1.0 - pow(absf(v * 2.0 - 1.0), 8.0)))
		return Vector3(-0.84 + cos(a) * 0.115 * close, 0.60 + sin(a) * 0.115 * close, lerpf(-0.30, 0.40, v)), cloth.lightened(0.04), true)
	Indoors._loaf(m, Vector3(-0.83, 0.22, 0.05), Vector3(0.16, 0.36, 0.68), cloth, 5.0, 16, 6)
	m.stuff = ""
	m.part(5, "hang")
	for i in 9:
		var x := -0.68 + (i % 5) * 0.27 + (0.135 if i > 4 else 0.0)
		var y: float = 0.24 + (float(top.call(x)) - 0.24) * (0.72 if i < 5 else 0.42) + 0.05
		m.ball(Vector3(x, y, -0.215), Vector3(0.021, 0.021, 0.012), HomeKit.GOLD, 7, 4)
	for z: float in [0.405]:
		m.ball(Vector3(-0.84, 0.60, z), Vector3(0.045, 0.045, 0.014), HomeKit.GOLD, 10, 5)
	m.part(6, "hang")
	HomeKit.cushion(m, Vector3(-0.60, 0.47, -0.02), Vector3(0.34, 0.12, 0.32), HomeKit.GOLD, HomeKit.CREAM)


## A scallop over the doors, and one door that doesn't quite shut on a striped sleeve.
static func _shell_wardrobe(m: MeshKit) -> void:
	var paint: Color = PAINT.shell_wardrobe
	m.stuff = "wood"
	m.part(1, "set")
	for x: float in [-0.34, 0.34]:
		for z: float in [-0.16, 0.16]:
			m.ball(Vector3(x, 0.055, z), Vector3(0.068, 0.060, 0.068), HomeKit.DARK_WOOD, 8, 5)
	_block(m, Vector3(0, 0.10, 0), Vector3(0.92, 0.20, 0.56), HomeKit.PALE_WOOD)
	m.part(2, "lay")
	_block(m, Vector3(0, 0.30, -0.01), Vector3(0.86, 1.33, 0.50), paint.darkened(0.06))
	m.part(3, "lay")
	for s: float in [-1.0, 1.0]:
		var leaf := Transform3D(Basis(Vector3.UP, 0.0 if s < 0.0 else 0.17), Vector3(s * 0.41, 0, 0.245))
		m.xf = leaf
		_block(m, Vector3(-s * 0.198, 0.34, 0.018), Vector3(0.385, 1.24, 0.040), paint.lightened(0.07))
		for y: float in [0.42, 1.02]:
			_block(m, Vector3(-s * 0.198, y, 0.040), Vector3(0.27, 0.46, 0.014), HomeKit.CREAM)
			for k in 5:  # A painted fan.
				var a := PI * 0.5 + (k - 2) * 0.42
				var foot := Vector3(-s * 0.198, y + 0.15, 0.056)
				m.tube([foot, foot + Vector3(cos(a), sin(a), 0) * 0.15], [0.006, 0.019], HomeKit.CORAL if k % 2 == 0 else HomeKit.GOLD, 5, 1)
		m.ball(Vector3(-s * 0.365, 0.94, 0.058), 0.024, HomeKit.BRASS, 8, 6)
		m.xf = Transform3D.IDENTITY
	m.part(4, "lay")
	m.box(Vector3(0, 1.63, 0.01), Vector3(0.98, 0.075, 0.62), HomeKit.PALE_WOOD, Vector3.ZERO, 0.012)
	m.part(5, "hang")
	for k in 9:  # Its ribs.
		var a := PI * 0.5 + (k - 4) * 0.34
		var way := Vector3(cos(a) * 1.15, sin(a), 0)
		var foot := Vector3(0, 1.70, 0.20)
		m.tube([foot, foot + way * 0.13 + Vector3(0, 0, 0.025), foot + way * (0.27 - 0.012 * absf(k - 4))], [0.016, 0.034, 0.042], HomeKit.CORAL.lightened(0.10 if k % 2 else 0.24), 6, 3)
	m.ball(Vector3(0, 1.715, 0.225), Vector3(0.075, 0.035, 0.035), HomeKit.CREAM, 9, 6)
	m.stuff = ""


## The lid is down to write on. Behind it are the pigeonholes, with a few letters in them.
static func _letter_desk(m: MeshKit) -> void:
	var paint: Color = PAINT.letter_desk
	var wood := HomeKit.PALE_WOOD
	m.stuff = "wood"
	m.part(1, "post")
	for x: float in [-0.36, 0.36]:
		for z: float in [-0.20, 0.17]:
			m.tube([Vector3(x * 1.08, 0.0, z * 1.15), Vector3(x * 0.98, 0.16, z), Vector3(x * 1.02, 0.36, z), Vector3(x, 0.50, z)], [0.022, 0.024, 0.036, 0.040], HomeKit.DARK_WOOD, 8, 7)
	m.part(2, "lay")
	_block(m, Vector3(0, 0.48, -0.02), Vector3(0.86, 0.19, 0.50), paint)
	_block(m, Vector3(0, 0.505, 0.225), Vector3(0.62, 0.135, 0.030), HomeKit.CREAM)
	m.ball(Vector3(0, 0.572, 0.255), 0.024, HomeKit.BRASS, 8, 6)
	m.part(3, "lay")  # What the lid shut on: two sides, a back, a top and what is between.
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * 0.41, 0.90, -0.13), Vector3(0.035, 0.46, 0.27), paint, Vector3.ZERO, 0.004)
	m.box(Vector3(0, 0.90, -0.255), Vector3(0.82, 0.46, 0.025), wood.darkened(0.16), Vector3.ZERO, 0.0)
	m.box(Vector3(0, 1.125, -0.12), Vector3(0.92, 0.050, 0.36), wood, Vector3.ZERO, 0.012)
	m.box(Vector3(0, 0.905, -0.14), Vector3(0.79, 0.018, 0.22), wood, Vector3.ZERO, 0.0)
	for x: float in [-0.20, 0.0, 0.20]:
		m.box(Vector3(x, 0.90, -0.14), Vector3(0.016, 0.44, 0.22), wood, Vector3.ZERO, 0.0)
	m.part(4, "lay")
	m.box(Vector3(0, 0.665, 0.14), Vector3(0.80, 0.030, 0.46), wood.lightened(0.08), Vector3.ZERO, 0.012)
	m.stuff = ""
	m.part(5, "set")
	for a: Array in [[-0.30, 0.95, 0.10, HomeKit.CREAM], [-0.27, 0.95, 0.03, Color("e6d8b8")], [0.09, 0.95, -0.06, HomeKit.CREAM], [0.31, 0.71, 0.08, HomeKit.CREAM], [-0.11, 0.71, -0.05, Color("e6d8b8")]]:
		m.box(Vector3(a[0], a[1] + 0.055, -0.09), Vector3(0.014, 0.13, 0.17), a[3], Vector3(0, 0, a[2]), 0.0)
	m.box(Vector3(-0.08, 0.699, 0.20), Vector3(0.24, 0.006, 0.17), HomeKit.CREAM, Vector3(0, 0.18, 0), 0.0)
	for i in 4:
		m.box(Vector3(-0.08, 0.7035, 0.145 + i * 0.032), Vector3(0.17 - 0.05 * float(i == 3), 0.002, 0.006), HomeKit.IRON, Vector3(0, 0.18, 0), 0.0)
	HomeKit.turned(m, Vector3(0.22, 0.695, 0.10), [[0.0, 0.0], [0.0, 0.045], [0.035, 0.050], [0.055, 0.024], [0.075, 0.030], [0.070, 0.0]], HomeKit.SEA, 12)
	m.tube([Vector3(0.22, 0.75, 0.10), Vector3(0.26, 0.88, 0.07), Vector3(0.33, 0.99, 0.05)], [0.005, 0.022, 0.004], HomeKit.CREAM, 6, 8)
