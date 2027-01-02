extends RefCounted
## Soap, a tune box, a tea box and an island of tiles. See FurnitureModels for what the constants here mean, and core/layered.gd for things made of other things.

const HEIGHT := {"soap": 0.26, "tune_box": 0.44, "tea_box": 0.87, "tile_island": 0.17}
const UNDER := {"soap": [0.30, 0.22, 0.75], "tune_box": [0.38, 0.28, 0.82], "tea_box": [0.40, 0.30, 0.82], "tile_island": [0.40, 0.40, 0.62]}
const MATTER := {"soap": "stone", "tune_box": "wood", "tea_box": "wood", "tile_island": "wood"}

const Play := preload("res://look/models/home/play.gd")
const PLAIN := Color("ffe9b8")  ## Soap with nothing in it but a coconut.
const COPPER := Color("c8713f")
const WALNUT := Color("8a5638")
const LINING := Color("5d3350")
const GREEN := Color("2f6f6a")
const LID := Vector3(0, 0.335, -0.235)  ## What the lid of the tune box turns about,
const DRUM := Vector3(0, 0.265, 0.03)  ## and the drum in it.
const CUPS_LEAST := 0.006  ## They stand small in the box, so their finest turning is left out there, in metres.
const TEA_LID := Vector3(0, 0.36, -0.255)

static var _kept := {}


## Drawn once and kept.
static func _once(key: String, draw: Callable) -> ArrayMesh:
	if _kept.size() > 60:
		_kept.clear()
	if not _kept.has(key):
		_kept[key] = draw.call()
	return _kept[key]


static func _drawn(seed_value: int, draw: Callable) -> ArrayMesh:
	var m := MeshKit.new(seed_value)
	draw.call(m)
	return Better.thinned(m.mesh())


static func own_look(thing: Dictionary) -> String:
	match thing.get("id"):
		"soap":
			var it := Soap.tidy(thing.get("look"))
			return "" if it.scent == "" and it.left == Soap.WASHES else JSON.stringify(it)
		"tea_box": return Layered.own_look(thing)
		"tile_island": return TableGames.isle_of(thing)
	return ""


static func own_mesh(id: String, own: String) -> ArrayMesh:
	if id == "tile_island":
		return TableModels.isle(own)
	var it: Variant = JSON.parse_string(own)
	if not it is Dictionary:
		it = {}
	match id:
		"soap":
			var bar := Soap.tidy(it)
			return _drawn(3, func(m: MeshKit) -> void: _bar_on_dish(m, bar.scent, bar.left))
		"tea_box": return _tea(it.get("parts", []) if it.get("parts") is Array else [], it.get("look", {}) if it.get("look") is Dictionary else {})
	return ObjectModels.get_mesh(id)


# --- An island of tiles -------------------------------------------------------------------------------------------


## Before it has one it is only what it stands on.
static func _tile_island(m: MeshKit) -> void:
	TableModels.stand(m)


# --- Soap ---------------------------------------------------------------------------------------------------------


static func soap_color(scent: String) -> Color:
	return PLAIN if not Wardrobe.dyes().has(scent) else PLAIN.lerp(Color(Wardrobe.dyes()[scent]), 0.62)


static func _soap(m: MeshKit) -> void:
	_bar_on_dish(m, "", Soap.WASHES)


static func _bar_on_dish(m: MeshKit, scent: String, left: int) -> void:
	m.stuff = "smooth"
	m.surf(28, 7, func(u: float, v: float) -> Vector3:  # A dish of its own, so that it dries.
		var line := [[0.0, 0.0], [0.0, 0.70], [0.030, 0.78], [0.075, 0.99], [0.092, 1.0], [0.090, 0.93], [0.045, 0.70], [0.040, 0.0]]
		var k := v * 7.0
		var i := mini(int(k), 6)
		var r := lerpf(line[i][1], line[i + 1][1], k - i)
		return Vector3(cos(u * TAU) * r * 0.31, lerpf(line[i][0], line[i + 1][0], k - i), sin(u * TAU) * r * 0.215),
		func(_u: float, v: float, _p: Vector3) -> Color: return Pottery.CLAY if v < 0.2 else HomeKit.CREAM if v > 0.5 and v < 0.75 else Color("2f7f8c"), true)
	for x: float in [-0.10, 0.0, 0.10]:  # Three ribs under the bar.
		m.tube([Vector3(x, 0.052, -0.10), Vector3(x, 0.056, 0.10)], [0.012, 0.012], Color("2f7f8c").lightened(0.08), 5, 2)
	bar(m, Vector3(0, 0.062, 0), scent, left)
	m.stuff = ""


## One bar with its foot at `at`. It gets smaller as it is used, and what is stamped in it wears away with it.
static func bar(m: MeshKit, at: Vector3, scent: String, left := Soap.WASHES, turn := 0.0) -> void:
	var c := soap_color(scent)
	var used := 1.0 - float(left) / Soap.WASHES
	var half := Vector3(0.215 - 0.050 * used, 0.066 - 0.026 * used, 0.140 - 0.030 * used)
	var spin := Basis(Vector3.UP, turn)
	var was := m.stuff
	m.stuff = "smooth"
	m.surf(32, 12, func(u: float, v: float) -> Vector3:  # Square with soft corners, and a hollow pressed in the top.
		var a := u * TAU
		var k := pow(pow(absf(cos(a)), 3.4) + pow(absf(sin(a)), 3.4), -1.0 / 3.4)
		var out := 0.0
		var up := 0.0
		if v < 0.62:
			var b := (v / 0.62 - 0.5) * PI
			out = 0.86 + 0.14 * pow(maxf(0.0, cos(b)), 0.6)
			up = half.y * (1.0 + sin(b))
		else:
			var t := (v - 0.62) / 0.38
			out = lerpf(0.86, 0.0, t)
			up = half.y * 2.0 - 0.016 * smoothstep(0.10, 0.34, t) * (1.0 - 0.7 * used)
		return at + spin * Vector3(cos(a) * k * out * half.x, up, sin(a) * k * out * half.z),
		func(_u: float, v: float, _p: Vector3) -> Color: return c.darkened(0.13 * (1.0 - smoothstep(0.0, 0.35, v)) + 0.10 * float(v > 0.68 and v < 0.76)), true)
	var top := at + Vector3(0, half.y * 2.0 - 0.012, 0)
	var rise := 0.016 * (1.0 - 0.75 * used)
	var ink := c.lightened(0.30) if c.v < 0.75 else c.darkened(0.16)
	if scent == "":  # A shell.
		for i in 7:
			var a := lerpf(-1.15, 1.15, i / 6.0)
			var tip := Vector3(sin(a) * 0.125, 0, -cos(a) * 0.125 + 0.055)
			m.tube([top + spin * Vector3(0, 0, 0.055), top + spin * (tip * 0.55 + Vector3(0, rise * 0.8, 0.02)), top + spin * tip], [0.006, 0.013, 0.012], ink, 6, 4)
		m.ball(top + spin * Vector3(0, 0, 0.060), Vector3(0.026, rise, 0.014), ink, 8, 4)
	else:  # A flower.
		for i in 6:
			var a := i * TAU / 6.0 + 0.26
			var way := spin * Vector3(cos(a), 0, sin(a))
			m.xf = Transform3D(Basis(Vector3.UP, -a + turn), top + way * 0.052)
			m.ball(Vector3.ZERO, Vector3(0.040, rise, 0.022), ink, 8, 4)
			m.xf = Transform3D.IDENTITY
		m.ball(top, Vector3(0.020, rise * 1.25, 0.020), HomeKit.GOLD.lerp(c, 0.35), 8, 5)
	m.stuff = was


## Two of them as they come out of the mould, for the bench.
static func bars(scent: String) -> ArrayMesh:
	return _once("bars:" + scent, func() -> ArrayMesh:
		return _drawn(5, func(m: MeshKit) -> void:
			bar(m, Vector3(0.0, 0.0, 0.0), scent)
			bar(m, Vector3(0.03, 0.135, 0.0), scent, Soap.WASHES, 0.45)))


# --- Tune box -----------------------------------------------------------------------------------------------------


static func _tune_box(m: MeshKit) -> void:
	_tune_case(m)
	m.xf = Transform3D(Basis.IDENTITY, LID)
	_lid(m)
	m.xf = Transform3D.IDENTITY


## Its four sides, standing on round feet, with copper at the corners and a key.
static func _tune_case(m: MeshKit) -> void:
	m.part(1, "lay")
	for x: float in [-0.27, 0.27]:
		for z: float in [-0.17, 0.17]:
			m.ball(Vector3(x, 0.045, z), Vector3(0.052, 0.050, 0.052), HomeKit.DARK_WOOD, 8, 5)
	m.stuff = "wood"
	_sides(m, 0.075, 0.260, Vector2(0.335, 0.235), 0.034, WALNUT)
	m.box(Vector3(0, 0.105, 0), Vector3(0.62, 0.04, 0.42), WALNUT.darkened(0.2))
	m.stuff = "brass"
	for x: float in [-0.326, 0.326]:
		for z: float in [-0.226, 0.226]:
			m.box(Vector3(x, 0.205, z), Vector3(0.040, 0.256, 0.040), COPPER, Vector3.ZERO, 0.004)
	m.tube([Vector3(0.33, 0.20, 0.05), Vector3(0.405, 0.20, 0.05)], [0.013, 0.013], HomeKit.BRASS, 6, 1)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(0.412, 0.20 + s * 0.040, 0.05), Vector3(0.014, 0.040, 0.030), HomeKit.BRASS, 8, 5)
	m.stuff = ""
	m.part(2, "hang")
	var glazes := [HomeKit.CORAL, HomeKit.GOLD, Color("4f9070"), Color("2f7f96"), HomeKit.CORAL, HomeKit.GOLD, Color("4f9070"), Color("2f7f96")]
	m.stuff = "smooth"
	for i in 8:  # The bars of the marimba, small, along the front.
		var tall := 0.150 - 0.011 * i
		m.box(Vector3(-0.217 + 0.062 * i, 0.205, 0.242), Vector3(0.044, tall, 0.018), glazes[i], Vector3.ZERO, 0.003)
	m.stuff = ""


static func _sides(m: MeshKit, foot: float, tall: float, half: Vector2, thick: float, color: Color) -> void:
	var y := foot + tall * 0.5
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(0, y, s * (half.y - thick * 0.5)), Vector3(half.x * 2.0, tall, thick), m.vary(color, 0.04), Vector3.ZERO, 0.006)
		m.box(Vector3(s * (half.x - thick * 0.5), y, 0), Vector3(thick, tall, half.y * 2.0 - thick * 2.0), m.vary(color.darkened(0.06), 0.04), Vector3.ZERO, 0.006)


## Drawn from its hinge, so that it can turn about it.
static func _lid(m: MeshKit) -> void:
	var middle := -LID.z
	m.stuff = "wood"
	Play._block(m, Vector3(0, 0.030, middle), Vector3(0.356, 0.030, 0.256), WALNUT.lightened(0.05), 0.16, 28, 6, 14.0)
	m.stuff = "brass"
	Play._block(m, Vector3(0, 0.060, middle), Vector3(0.262, 0.010, 0.168), COPPER, 0.30, 24, 6, 8.0)
	m.stuff = "smooth"
	Play._block(m, Vector3(0, 0.068, middle), Vector3(0.235, 0.010, 0.142), Color("fff0cc"), 0.30, 24, 6, 8.0)
	for n: Array in [[-0.085, 0.022], [0.055, -0.012]]:  # Two notes, tied.
		m.ball(Vector3(n[0], 0.080, middle + n[1] + 0.045), Vector3(0.036, 0.012, 0.027), LINING, 9, 5)
		m.tube([Vector3(n[0] + 0.032, 0.082, middle + n[1] + 0.045), Vector3(n[0] + 0.032, 0.082, middle + n[1] - 0.075)], [0.0085, 0.0085], LINING, 5, 1)
	m.tube([Vector3(-0.058, 0.083, middle - 0.050), Vector3(0.092, 0.083, middle - 0.084)], [0.015, 0.015], LINING, 5, 1)
	m.stuff = ""


## While it plays: the case with its works in sight, and what moves, each by itself. They are only there as long as the tune.
static func tune_case() -> ArrayMesh:
	return _once("tune_case", func() -> ArrayMesh:
		return _drawn(2, func(m: MeshKit) -> void:
			_tune_case(m)
			m.stuff = "cloth"
			m.box(Vector3(0, 0.150, 0), Vector3(0.60, 0.06, 0.40), LINING, Vector3.ZERO, 0.004)
			m.stuff = "brass"
			for x: float in [-0.255, 0.255]:
				m.box(Vector3(x, 0.215, DRUM.z), Vector3(0.024, 0.13, 0.07), HomeKit.BRASS, Vector3.ZERO, 0.003)
			for i in 8:  # The comb.
				m.box(Vector3(-0.182 + 0.052 * i, 0.268, 0.150), Vector3(0.034, 0.012, 0.100 - 0.004 * i), Color("e8dcc0"), Vector3(0.10, 0, 0), 0.002)
			m.box(Vector3(0, 0.235, 0.182), Vector3(0.44, 0.06, 0.030), HomeKit.BRASS, Vector3.ZERO, 0.003)
			m.stuff = ""))


static func tune_lid() -> ArrayMesh:
	return _once("tune_lid", func() -> ArrayMesh: return _drawn(2, _lid))


## The drum, about its own middle, with a pin for each note of the tune.
static func tune_drum(notes: Array) -> ArrayMesh:
	return _once("drum" + str(notes), func() -> ArrayMesh:
		return _drawn(2, func(m: MeshKit) -> void:
			m.stuff = "brass"
			m.surf(20, 4, func(u: float, v: float) -> Vector3:
				var out: float = [0.0, 0.066, 0.066, 0.066, 0.0][roundi(v * 4.0)]
				return Vector3([-0.235, -0.235, 0.0, 0.235, 0.235][roundi(v * 4.0)], cos(u * TAU) * out, sin(u * TAU) * out), COPPER, true)
			for i in notes.size():
				if int(notes[i]) != HomeTune.QUIET:
					var a := i * TAU / HomeTune.STEPS
					m.ball(Vector3(-0.182 + 0.052 * int(notes[i]), cos(a) * 0.070, sin(a) * 0.070), 0.014, Color("ffe3a0"), 6, 4)
			m.stuff = ""))


# --- Tea box ------------------------------------------------------------------------------------------------------


## In its picture it stands open, with two cups in it.
static func _tea_box(m: MeshKit) -> void:
	_tea_case(m)
	_inside(m, "")
	_tea_lid_open(m)
	for i in 2:
		HomeKit.cup(m, _cup_at(i), [Color("c9587c"), Color("e0a03a")][i], 1.55)


static func _tea_case(m: MeshKit) -> void:
	m.part(1, "lay")
	m.stuff = "wood"
	for x: float in [-0.29, 0.29]:
		m.box(Vector3(x, 0.028, 0), Vector3(0.07, 0.056, 0.46), HomeKit.DARK_WOOD, Vector3.ZERO, 0.006)
	_sides(m, 0.055, 0.300, Vector2(0.365, 0.255), 0.034, GREEN)
	m.box(Vector3(0, 0.085, 0), Vector3(0.67, 0.04, 0.45), GREEN.darkened(0.25), Vector3.ZERO, 0.0)
	m.stuff = "smooth"
	for y: float in [0.095, 0.322]:  # A cream line round it, above and below.
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(0, y, s * 0.257), Vector3(0.735, 0.018, 0.012), HomeKit.CREAM, Vector3.ZERO, 0.0)
			m.box(Vector3(s * 0.367, y, 0), Vector3(0.012, 0.018, 0.515), HomeKit.CREAM, Vector3.ZERO, 0.0)
	for s: float in [-1.0, 1.0]:  # Two leaves and a bud on the front.
		m.xf = Transform3D(Basis(Vector3.BACK, -s * 0.85), Vector3(s * 0.050, 0.205, 0.258))
		m.ball(Vector3.ZERO, Vector3(0.026, 0.066, 0.012), HomeKit.GOLD.lightened(0.10), 7, 4)
	m.xf = Transform3D.IDENTITY
	m.ball(Vector3(0, 0.262, 0.258), Vector3(0.018, 0.034, 0.012), HomeKit.CORAL, 6, 4)
	m.tube([Vector3(0, 0.150, 0.258), Vector3(0, 0.240, 0.260)], [0.008, 0.006], HomeKit.GOLD, 5, 2)
	m.stuff = "rope"
	for s: float in [-1.0, 1.0]:  # A rope at each end to carry it by.
		m.tube([Vector3(s * 0.366, 0.27, -0.10), Vector3(s * 0.405, 0.215, -0.055), Vector3(s * 0.412, 0.195, 0.0), Vector3(s * 0.405, 0.215, 0.055), Vector3(s * 0.366, 0.27, 0.10)], [0.018, 0.017, 0.016, 0.017, 0.018], HomeKit.ROPE, 5, 4)
	m.stuff = ""


## The lining, a board down the middle and the leaves on its right.
static func _inside(m: MeshKit, blend: String) -> void:
	m.stuff = "cloth"
	m.box(Vector3(0, 0.168, 0), Vector3(0.66, 0.03, 0.44), Color("d9b98a"), Vector3.ZERO, 0.004)
	m.stuff = "wood"
	m.box(Vector3(0.075, 0.215, 0), Vector3(0.026, 0.20, 0.44), GREEN.darkened(0.12), Vector3.ZERO, 0.004)
	m.stuff = "leaf"
	var leaves: Array = Tea.parts(blend) if Tea.is_blend(blend) else ["ginger", "sea_spinach"]
	var tints: Array = leaves.map(func(id: String) -> Color: return Tea.color([{"id": id, "dry": true}]))
	m.surf(14, 3, func(u: float, v: float) -> Vector3:
		var k := pow(pow(absf(cos(u * TAU)), 5.0) + pow(absf(sin(u * TAU)), 5.0), -0.2)
		var out := 1.0 - v
		return Vector3(0.208 + cos(u * TAU) * k * out * 0.112, 0.265 + 0.045 * sin(v * PI * 0.5) + 0.008 * sin(u * 40.0 + v * 7.0), sin(u * TAU) * k * out * 0.205), (tints[0] as Color).darkened(0.22), true)
	for i in 12:
		var a := i * 2.4
		var r := sqrt((i + 0.5) / 12.0)
		m.xf = Transform3D(Basis(Vector3.UP, i * 1.7) * Basis(Vector3.RIGHT, 0.35 * sin(i * 2.1)), Vector3(0.208 + cos(a) * r * 0.090, 0.318 - 0.030 * r + 0.006 * (i % 3), sin(a) * r * 0.175))
		m.ball(Vector3.ZERO, Vector3(0.048, 0.009, 0.019), (tints[i % tints.size()] as Color).lightened(0.10 * (i % 3)), 4, 3)
	m.xf = Transform3D.IDENTITY
	m.stuff = ""


static func _tea_lid(m: MeshKit) -> void:
	var middle := -TEA_LID.z
	m.stuff = "wood"
	Play._block(m, Vector3(0, 0.032, middle), Vector3(0.384, 0.032, 0.274), GREEN.lightened(0.04), 0.14, 16, 5, 14.0)
	m.stuff = "smooth"
	Play._block(m, Vector3(0, 0.064, middle), Vector3(0.300, 0.010, 0.192), HomeKit.CREAM, 0.26, 16, 5, 8.0)
	Play._block(m, Vector3(0, 0.070, middle), Vector3(0.278, 0.010, 0.170), Color("2f7f96"), 0.26, 16, 5, 8.0)
	for i in 5:  # A sprig along it.
		for s: float in [-1.0, 1.0]:
			m.xf = Transform3D(Basis(Vector3.UP, -s * 0.9), Vector3(-0.150 + 0.072 * i, 0.082, middle + s * 0.040))
			m.ball(Vector3.ZERO, Vector3(0.046, 0.008, 0.019), HomeKit.CREAM, 6, 3)
	m.xf = Transform3D.IDENTITY
	m.tube([Vector3(-0.20, 0.082, middle), Vector3(0.19, 0.082, middle)], [0.008, 0.006], HomeKit.CREAM, 5, 1)
	m.stuff = ""


static func _tea_lid_open(m: MeshKit) -> void:
	m.part(3, "hang")
	m.xf = Transform3D(Basis(Vector3.RIGHT, -1.80), TEA_LID + Vector3(0, 0.0, -0.014))
	var middle := -TEA_LID.z
	m.stuff = "wood"
	Play._block(m, Vector3(0, 0.032, middle), Vector3(0.384, 0.032, 0.274), GREEN.lightened(0.04), 0.14, 16, 5, 14.0)
	m.stuff = "cloth"
	Play._block(m, Vector3(0, -0.004, middle), Vector3(0.320, 0.010, 0.210), Color("d9b98a"), 0.24, 12, 5, 8.0)
	m.stuff = ""
	m.xf = Transform3D.IDENTITY


static func _cup_at(i: int) -> Vector3:
	return Vector3(-0.135, 0.184, -0.105 + 0.210 * i)


static func _tea(parts: Array, look: Dictionary) -> ArrayMesh:
	var open := is_same(look.get("open"), true)
	var j := Join.new()
	j.add(_once("tea" + (str(look.get("blend", "")) if open else ":shut"), func() -> ArrayMesh:
		return _drawn(4, func(m: MeshKit) -> void:
			_tea_case(m)
			if open:
				_inside(m, str(look.get("blend", "")))
				_tea_lid_open(m)
			else:
				m.xf = Transform3D(Basis.IDENTITY, TEA_LID)
				_tea_lid(m)
				m.xf = Transform3D.IDENTITY)))
	if open:
		j.least = CUPS_LEAST
		for i in 2:
			var part: Variant = parts[i] if i < parts.size() else null
			var cup := cup_of(part)
			var box := cup.get_aabb()
			var size := minf(0.185 / maxf(box.size.x, box.size.z), 0.165 / box.size.y)
			j.add(Better.thinned(cup), Transform3D(Basis(Vector3.UP, 0.6 + i * 1.1).scaled(Vector3.ONE * size), _cup_at(i) - Vector3(0, box.position.y * size, 0)))
	return j.mesh()


## The cup that somebody made, or a usual one if that can't be read.
static func cup_of(part: Variant, full := false) -> ArrayMesh:
	var look: Dictionary = part.look if part is Dictionary and part.get("look") is Dictionary else Pottery.tidy({"glaze": "pigface"})
	return PotteryModels.made(ClayThings.CUP, look.merged({"full": full}, true) if full else look)
