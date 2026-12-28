extends RefCounted
## What comes off the workbench: feeders, of which no two need be alike, and channels that carry water. The rules are in
## core/workshop.gd. See FurnitureModels for what these constants mean.

const HEIGHT := {"feeder": 1.20, "channel_driftwood": 0.11, "channel_clay": 0.11, "channel_copper": 0.11,
	"reed_nest": 1.28, "bark_hollow": 1.30, "sandstone_bank": 0.98, "wax_lamp": 0.82, "wax_lamp_off": 0.82, "copper_bell": 1.36, "glasshouse": 2.05}
const UNDER := {"feeder": [0.44, 0.42, 0.78], "channel_driftwood": [0.50, 0.30, 0.45], "channel_clay": [0.50, 0.30, 0.45], "channel_copper": [0.50, 0.30, 0.45],
	"reed_nest": [0.34, 0.32, 0.72], "bark_hollow": [0.34, 0.34, 0.76], "sandstone_bank": [0.50, 0.40, 0.84], "wax_lamp": [0.30, 0.30, 0.80], "copper_bell": [0.48, 0.26, 0.66],
	"glasshouse": [1.04, 1.04, 0.74]}
const MATTER := {"feeder": "wood", "channel_driftwood": "wood", "channel_clay": "stone", "channel_copper": "stone",
	"reed_nest": "wood", "bark_hollow": "wood", "sandstone_bank": "stone", "wax_lamp": "stone", "copper_bell": "wood", "glasshouse": "stone"}
const TOUCH := {"feeder": [Vector3(0, 0.45, 0), Vector3(0, 0.95, 0)], "reed_nest": [Vector3(0, 0.40, 0), Vector3(0, 0.85, 0)], "bark_hollow": [Vector3(0, 0.35, 0), Vector3(0, 0.95, 0)],
	"copper_bell": [Vector3(0, 0.85, 0), Vector3(-0.4, 0.5, 0), Vector3(0.4, 0.5, 0)],
	"glasshouse": [Vector3(0, 0.15, 0.98), Vector3(0, 0.15, -0.98), Vector3(0.98, 0.15, 0), Vector3(-0.98, 0.15, 0), Vector3(0.7, 0.15, 0.95), Vector3(-0.7, 0.15, 0.95)]}
const RIM := {"driftwood": Color("d8b27a"), "clay": Color("e6c49a"), "copper": Color("73a996"),
	"reeds": Color("e9c46a"), "bark": Color("7fa88a"), "sandstone": Color("5f9aa3"), "wax": Color("4f8f94"), "glass": Color("8fb9a4")}  ## Where the colour goes.
const PAINT := {"channel_driftwood": RIM.driftwood, "channel_clay": RIM.clay, "channel_copper": RIM.copper,
	"reed_nest": RIM.reeds, "bark_hollow": RIM.bark, "sandstone_bank": RIM.sandstone, "wax_lamp": RIM.wax, "copper_bell": RIM.copper, "glasshouse": RIM.glass}
const SOIL := {"glasshouse": 0.20}
const CEILING := {"glasshouse": 1.35}
const LAMPS := {"wax_lamp": [Vector3(0, 0.50, 0.06), 0.85]}
const MOVES := {"copper_bell": {"bell": BELL}}
const BELL := Vector3(0, 1.13, 0)  ## What the bell swings from.
const UNDER_ROOF := 0.86  ## How large a plant is in a glasshouse.

const WOOD := Color("a5825c")
const CLAY := Color("c9714f")
const COPPER := Color("c67a4c")
const BODY := {"driftwood": WOOD, "clay": CLAY, "copper": COPPER}
const WATER := Color("63b3c4")
const DISH := {"driftwood": 0.62, "clay": 0.34, "copper": 0.60}  ## How high the food lies.
const WIDE := {"driftwood": 0.25, "clay": 0.30, "copper": 0.24}  ## And how far it is spread.


static func _stuff(of: String) -> String:
	return {"driftwood": "wood", "clay": "thrown", "copper": "iron"}[of]


# --- Feeders ----------------------------------------------------------------------------------------------------------


static func own_look(thing: Dictionary) -> String:
	if thing.id != "feeder":
		return ""
	var with := Workshop.tidy(thing.get("look"))
	return "%s,%s,%s,%d,%d" % [with.of, with.paint, with.mark, Workshop.food(thing), Workshop.left(thing).size()]


static func own_mesh(_id: String, own: String) -> ArrayMesh:
	var about := own.split(",")
	var m := MeshKit.new(5)
	_draw(m, about[0], about[1], about[2], about[3].to_int(), about[4].to_int())
	return m.mesh()


static func _feeder(m: MeshKit) -> void:
	_draw(m, "driftwood", "", "", 3, 0)


static func colour(of: String, paint: String) -> Color:
	return RIM[of] if paint == "" else Pottery.colour(paint)


static func _draw(m: MeshKit, of: String, paint: String, mark: String, food: int, left: int) -> void:
	var glaze := colour(of, paint)
	m.stuff = _stuff(of)
	match of:
		"driftwood": _table(m, glaze, mark)
		"clay": _bowl(m, glaze, mark)
		"copper": _hanging(m, glaze, mark)
	m.stuff = ""
	m.part(6, "hang")
	var at := Vector3(0, DISH[of], 0)
	for i in food * 4:  # Round fruit, some of each colour, in a heap that goes down.
		var a := i * 2.4
		var r: float = WIDE[of] * 0.72 * sqrt((i % 12 + 0.5) / 12.0)
		m.ball(at + Vector3(cos(a) * r, 0.035 + 0.05 * (i / 12), sin(a) * r), 0.042, m.vary([Color("c8405a"), Color("e8a13a"), Color("7d4a8c")][i % 3], 0.04), 7, 5)
	for i in left:  # Seeds, larger than life so that they are seen, at the front edge.
		m.ball(at + Vector3(-0.10 + 0.10 * i, 0.045, WIDE[of] * 0.92), Vector3(0.034, 0.026, 0.048), Color("fff0b8"), 8, 6)


## The pattern goes round something that is `wide` across there: `at` gives the point at an angle and a height from 0 to 1.
static func _marks(m: MeshKit, mark: String, glaze: Color, at: Callable, thick := 0.012) -> void:
	var light := Color("fff4dc") if glaze.get_luminance() < 0.72 else Color("2f6f78")
	match mark:
		"bands":
			for h: float in [0.28, 0.72]:
				m.tube(range(25).map(func(i: int) -> Vector3: return at.call(i * TAU / 24.0, h)), range(25).map(func(_i: int) -> float: return thick), light, 5, 24)
		"waves":
			m.tube(range(49).map(func(i: int) -> Vector3: return at.call(i * TAU / 48.0, 0.5 + 0.28 * sin(i * TAU / 6.0))), range(49).map(func(_i: int) -> float: return thick), light, 5, 48)
		"dots":
			for i in 12:
				m.ball(at.call(i * TAU / 12.0, 0.5), thick * 2.1, light, 7, 5)


## A tray on a post, under a round roof.
static func _table(m: MeshKit, glaze: Color, mark: String) -> void:
	m.part(1, "post")
	m.tube([Vector3(0.015, 0, 0), Vector3(-0.01, 0.30, 0.01), Vector3(0, 0.60, 0)], [0.062, 0.050, 0.055], WOOD, 9, 4)
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		m.tube([Vector3(cos(a) * 0.24, 0.0, sin(a) * 0.24), Vector3(cos(a) * 0.03, 0.24, sin(a) * 0.03)], [0.030, 0.026], WOOD.darkened(0.10), 7, 1)
	m.part(2, "lay")
	HomeKit.turned(m, Vector3.ZERO, [[0.575, 0.0], [0.575, 0.30], [0.60, 0.325], [0.655, 0.325], [0.655, 0.295], [0.62, 0.285], [0.615, 0.0]], WOOD.lightened(0.10), 20)
	m.part(3, "post")
	for i in 3:
		var a := i * TAU / 3.0 + PI / 6.0
		m.stick(Vector3(cos(a) * 0.27, 0.62, sin(a) * 0.27), Vector3(cos(a) * 0.25, 0.98, sin(a) * 0.25), 0.018, WOOD.darkened(0.05), 6)
	m.part(4, "shape")
	var line := [[0.955, 0.37], [0.975, 0.39], [1.00, 0.375], [1.07, 0.26], [1.13, 0.13], [1.165, 0.04], [1.17, 0.0]]
	HomeKit.turned(m, Vector3.ZERO, [[0.955, 0.0]] + line, glaze, 24)
	m.part(5, "hang")
	m.ball(Vector3(0, 1.175, 0), 0.036, WOOD, 9, 6)
	_marks(m, mark, glaze, func(a: float, h: float) -> Vector3:
		var r := lerpf(0.365, 0.20, h)
		return Vector3(cos(a) * r, lerpf(1.012, 1.105, h), sin(a) * r))


## A wide bowl on a foot, low enough for whoever hops.
static func _bowl(m: MeshKit, glaze: Color, mark: String) -> void:
	m.part(1, "set")
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.19], [0.03, 0.195], [0.07, 0.13], [0.16, 0.11], [0.20, 0.14]], CLAY, 20)
	m.part(2, "shape")
	HomeKit.turned(m, Vector3.ZERO, [[0.19, 0.0], [0.19, 0.15], [0.22, 0.26], [0.29, 0.345], [0.37, 0.375], [0.395, 0.372], [0.39, 0.345], [0.345, 0.325], [0.33, 0.0]],
		func(_u: float, v: float, _p: Vector3) -> Color: return CLAY.lightened(0.10) if v > 0.90 or v < 0.10 else glaze, 26)
	m.part(5, "hang")
	_marks(m, mark, glaze, func(a: float, h: float) -> Vector3:
		var r := lerpf(0.325, 0.378, h)
		return Vector3(cos(a) * r, lerpf(0.262, 0.355, h), sin(a) * r))


## A bright dish hung from a crook.
static func _hanging(m: MeshKit, glaze: Color, mark: String) -> void:
	m.part(1, "post")
	m.tube([Vector3(-0.30, 0, 0), Vector3(-0.31, 0.60, 0), Vector3(-0.27, 1.02, 0), Vector3(-0.10, 1.17, 0), Vector3(0.0, 1.11, 0)], [0.030, 0.027, 0.025, 0.022, 0.018], COPPER.darkened(0.16), 9, 16)
	HomeKit.turned(m, Vector3(-0.30, 0, 0), [[0.0, 0.0], [0.0, 0.13], [0.025, 0.13], [0.05, 0.04]], COPPER.darkened(0.16), 14)
	m.part(3, "rope")
	for i in 3:
		var a := i * TAU / 3.0 + PI * 0.5
		m.stick(Vector3(cos(a) * 0.275, 0.665, sin(a) * 0.275), Vector3(0, 1.10, 0), 0.008, COPPER.darkened(0.05), 5)
	m.part(4, "shape")
	HomeKit.turned(m, Vector3.ZERO, [[0.50, 0.0], [0.505, 0.10], [0.54, 0.20], [0.60, 0.265], [0.665, 0.29], [0.68, 0.285], [0.67, 0.265], [0.61, 0.24], [0.59, 0.0]],
		func(_u: float, v: float, _p: Vector3) -> Color: return COPPER.lightened(0.12) if v > 0.55 or v < 0.10 else glaze, 26)
	m.part(5, "hang")
	_marks(m, mark, glaze, func(a: float, h: float) -> Vector3:
		var r := lerpf(0.235, 0.288, h)
		return Vector3(cos(a) * r, lerpf(0.565, 0.655, h), sin(a) * r), 0.010)


# --- Shelters ---------------------------------------------------------------------------------------------------------


## A ring round a doorway that faces +z, and the dark behind it.
static func _door(m: MeshKit, at: Vector3, wide: float, color: Color, thick := 0.026) -> void:
	m.stuff = ""
	m.ball(at - Vector3(0, 0, 0.012), Vector3(wide, wide, 0.022), Color("33241f"), 16, 5)
	m.tube(range(19).map(func(i: int) -> Vector3: return at + Vector3(cos(i * TAU / 18.0), sin(i * TAU / 18.0), 0) * wide), range(19).map(func(_i: int) -> float: return thick), color, 6, 18)


## A drop of woven reeds hung from a crook, with a sill for whoever lives there.
static func _reed_nest(m: MeshKit) -> void:
	var reed := Color("c9a24f")
	m.stuff = "wood"
	m.part(1, "post")
	m.tube([Vector3(0.02, 0, -0.26), Vector3(0.0, 0.62, -0.30), Vector3(0.0, 1.10, -0.26), Vector3(0, 1.26, -0.10), Vector3(0, 1.20, 0.02)], [0.040, 0.034, 0.030, 0.026, 0.018], WOOD, 9, 16)
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		m.tube([Vector3(cos(a) * 0.20, 0, -0.27 + sin(a) * 0.20), Vector3(cos(a) * 0.02, 0.20, -0.28 + sin(a) * 0.02)], [0.024, 0.020], WOOD.darkened(0.12), 6, 1)
	m.stuff = "leaf"
	m.part(2, "hang")
	var shape := func(h: float) -> float: return 0.265 * pow(sin(PI * pow(clampf(h, 0.0, 1.0), 0.80)), 0.72) + 0.012
	m.surf(24, 18, func(u: float, v: float) -> Vector3:  # Bands that go over and under, a row at a time.
		var row := roundi(v * 18.0)
		var out: float = shape.call(v) + (0.010 if (roundi(u * 24.0) + row) % 2 else -0.004)
		return Vector3(cos(u * TAU) * out, 0.46 + 0.70 * v, sin(u * TAU) * out),
		func(u: float, v: float, _p: Vector3) -> Color: return reed.lightened(0.16) if (roundi(u * 24.0) + roundi(v * 18.0)) % 2 else reed.darkened(0.10), true)
	for i in 7:  # Loose ends below.
		var a := i * TAU / 7.0
		m.stick(Vector3(cos(a) * 0.03, 0.49, sin(a) * 0.03), Vector3(cos(a) * 0.09, 0.36 - 0.02 * (i % 3), sin(a) * 0.09), 0.007, reed.lightened(0.10), 4)
	m.part(3, "hang")
	_door(m, Vector3(0, 0.80, 0.262), 0.090, PAINT.reed_nest)
	m.stuff = "wood"
	m.stick(Vector3(0, 0.655, 0.20), Vector3(0, 0.640, 0.44), 0.016, WOOD, 7)
	m.stuff = ""


## A roll of paperbark on a post, with a knothole to go in by.
static func _bark_hollow(m: MeshKit) -> void:
	var pale := Color("ead9c2")
	m.stuff = "wood"
	m.part(1, "post")
	m.tube([Vector3(0.01, 0, 0), Vector3(-0.01, 0.30, 0), Vector3(0, 0.56, 0)], [0.075, 0.060, 0.070], WOOD.darkened(0.08), 9, 4)
	for i in 4:
		var a := i * TAU / 4.0 + 0.6
		m.tube([Vector3(cos(a) * 0.25, 0, sin(a) * 0.25), Vector3(cos(a) * 0.04, 0.22, sin(a) * 0.04)], [0.030, 0.026], WOOD.darkened(0.14), 7, 1)
	m.part(2, "set")
	m.surf(30, 7, func(u: float, v: float) -> Vector3:
		var torn := 0.018 * sin(u * TAU * 5.0 + v * 9.0)
		var out: float = [0.0, 0.215, 0.235, 0.228, 0.226, 0.232, 0.225, 0.0][roundi(v * 7)] + (torn if v > 0.1 and v < 0.95 else 0.0)
		return Vector3(cos(u * TAU) * out, [0.54, 0.54, 0.58, 0.72, 0.86, 1.00, 1.10, 1.10][roundi(v * 7)], sin(u * TAU) * out),
		func(u: float, v: float, _p: Vector3) -> Color: return pale.darkened(0.10 + 0.10 * sin(u * TAU * 7.0)) if roundi(u * 30.0 + v * 7.0) % 4 else Color("b98d72"), true)
	for i in 4:  # Where it peels.
		var a := 0.9 + i * 1.35
		var from := Vector3(cos(a) * 0.235, 0.66 + 0.09 * i, sin(a) * 0.235)
		m.tube([from, from * Vector3(1.22, 1, 1.22) + Vector3(0, 0.05, 0), from * Vector3(1.30, 1, 1.30) + Vector3(0, 0.0, 0)], [0.030, 0.022, 0.006], pale.lightened(0.10), 5, 4)
	m.part(3, "shape")
	m.stuff = "thrown"
	HomeKit.turned(m, Vector3.ZERO, [[1.075, 0.0], [1.075, 0.305], [1.095, 0.325], [1.115, 0.310], [1.20, 0.16], [1.26, 0.05], [1.27, 0.0]], PAINT.bark_hollow, 22)
	m.part(4, "hang")
	_door(m, Vector3(0.0, 0.88, 0.236), 0.092, WOOD.lightened(0.06), 0.030)
	m.stuff = "wood"
	m.tube([Vector3(0.0, 0.70, 0.20), Vector3(0.01, 0.705, 0.36), Vector3(-0.03, 0.74, 0.46)], [0.030, 0.024, 0.014], WOOD, 7, 6)
	m.stuff = ""


## A small cliff in its layers, with three doors in the front and grass on top.
static func _sandstone_bank(m: MeshKit) -> void:
	var layers := [Color("d99a5b"), Color("ecc48b"), Color("c97f4d"), Color("f0d3a0"), Color("dba869"), Color("e8bd84")]
	m.stuff = "rock"
	for i in 6:
		m.part(1 + i / 2, "set")
		var high := 0.135
		var deep := 0.36 - 0.022 * i + 0.012 * (i % 2)
		m.surf(26, 5, func(u: float, v: float) -> Vector3:
			var k := roundi(v * 5)
			var c := cos(u * TAU)
			var s_ := sin(u * TAU)
			var round_ := pow(pow(absf(c), 3.4) + pow(absf(s_), 3.4), -1.0 / 3.4)
			var out: float = [0.0, 0.97, 1.0, 1.0, 0.97, 0.0][k] * (1.0 + 0.018 * sin(u * TAU * 4.0 + i * 1.7))
			return Vector3(c * round_ * (0.46 - 0.018 * i) * out, i * high + [0.0, 0.0, 0.025, high - 0.02, high + 0.006, high + 0.006][k], s_ * round_ * deep * out - 0.03), m.vary(layers[i], 0.03), true)
	m.stuff = ""
	m.part(4, "hang")
	for d: Array in [[Vector3(-0.17, 0.60, 0.270), 0.070], [Vector3(0.12, 0.655, 0.262), 0.066], [Vector3(0.03, 0.40, 0.292), 0.060]]:
		_door(m, d[0], d[1], PAINT.sandstone_bank, 0.021)
	m.stuff = "rock"
	m.ball(Vector3(-0.17, 0.485, 0.315), Vector3(0.13, 0.030, 0.085), layers[3], 11, 5, 0.03)
	m.stuff = "leaf"
	m.part(5, "hang")
	for at: Vector3 in [Vector3(-0.24, 0.80, -0.08), Vector3(0.05, 0.81, -0.12), Vector3(0.27, 0.80, -0.02)]:
		m.tuft(at, 6, 0.17, Color("8a9a55"), Color("e6d890"), 0.026, 0.6)
	m.stuff = ""


# --- Light, a bell and glass ------------------------------------------------------------------------------------------


static func _wax_lamp(m: MeshKit) -> void: _wax(m, true)
static func _wax_lamp_off(m: MeshKit) -> void: _wax(m, false)


## A honeycomb rolled up round a wick, in a glazed dish on a foot.
static func _wax(m: MeshKit, lit: bool) -> void:
	m.stuff = "thrown"
	m.part(1, "set")
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.20], [0.03, 0.205], [0.07, 0.10], [0.16, 0.075], [0.20, 0.13], [0.235, 0.255], [0.265, 0.275], [0.27, 0.255], [0.245, 0.20], [0.24, 0.0]], PAINT.wax_lamp, 22)
	m.stuff = "smooth"
	m.part(2, "shape")
	m.glow = 0.55 if lit else 0.0
	var honey := Color("f2b544") if lit else Color("d99a3a")
	m.surf(24, 10, func(u: float, v: float) -> Vector3:  # Cells in rows, every other row half a cell along.
		var row := roundi(v * 10)
		var out: float = [0.0, 0.150, 0.158, 0.158, 0.158, 0.158, 0.158, 0.156, 0.150, 0.110, 0.0][row]
		var a := (u + (row % 2) / 48.0) * TAU
		if row > 0 and row < 9:
			out += 0.011 * (1.0 if roundi(u * 24.0) % 2 else -1.0)
		return Vector3(cos(a) * out, [0.24, 0.24, 0.29, 0.335, 0.38, 0.425, 0.47, 0.515, 0.56, 0.585, 0.575][row], sin(a) * out),
		func(u: float, v: float, _p: Vector3) -> Color: return honey.lightened(0.14) if roundi(u * 24.0) % 2 else honey.darkened(0.10), true)
	m.glow = 0.0
	m.stuff = ""
	m.part(3, "hang")
	m.stick(Vector3(0, 0.57, 0), Vector3(0.006, 0.635, 0), 0.010, Color("4a3426"), 5)
	if lit:
		HomeKit.flame(m, Vector3(0.004, 0.62, 0), 0.17)


## Two posts and a beam. The bell hangs from it and swings by itself.
static func _copper_bell(m: MeshKit) -> void:
	m.stuff = "wood"
	for side: float in [-1.0, 1.0]:
		m.part(1 if side < 0.0 else 2, "post")
		m.tube([Vector3(side * 0.42, 0, 0), Vector3(side * 0.405, 0.62, 0), Vector3(side * 0.39, 1.24, 0)], [0.052, 0.044, 0.042], WOOD, 9, 4)
		m.stick(Vector3(side * 0.415, 0.02, 0.21), Vector3(side * 0.405, 0.40, 0.0), 0.026, WOOD.darkened(0.10), 7)
		m.stick(Vector3(side * 0.415, 0.02, -0.21), Vector3(side * 0.405, 0.40, 0.0), 0.026, WOOD.darkened(0.10), 7)
	m.part(3, "lay")
	m.tube([Vector3(-0.49, 1.225, 0), Vector3(0, 1.262, 0), Vector3(0.49, 1.225, 0)], [0.046, 0.052, 0.046], WOOD.lightened(0.08), 9, 8)
	m.stuff = ""
	m.part(4, "rope")
	for side: float in [-1.0, 1.0]:
		HomeKit.binding(m, Vector3(side * 0.39, 1.165, 0), 0.052, 0.075)


static func _copper_bell__bell(m: MeshKit) -> void:
	var paint: Color = PAINT.copper_bell
	m.part(5, "hang")
	m.stick(BELL + Vector3(0, 0.10, 0), BELL - Vector3(0, 0.03, 0), 0.016, HomeKit.ROPE, 6)
	m.stuff = "brass"
	HomeKit.turned(m, BELL, [[-0.56, 0.0], [-0.545, 0.235], [-0.565, 0.262], [-0.545, 0.275], [-0.49, 0.248], [-0.40, 0.205], [-0.36, 0.198], [-0.27, 0.185], [-0.14, 0.165], [-0.06, 0.115], [-0.02, 0.035], [-0.015, 0.0]],
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("3b2a24") if v < 0.10 else (paint if v > 0.42 and v < 0.70 else COPPER.lightened(0.10)), 26)
	m.stick(BELL - Vector3(0, 0.45, 0), BELL - Vector3(0, 0.60, 0), 0.013, HomeKit.IRON, 6)
	m.ball(BELL - Vector3(0, 0.615, 0), 0.042, HomeKit.IRON, 9, 6)
	m.stuff = ""


const SEA_GLASS := [Color("7fd0c0"), Color("b5e4c4"), Color("e9f5ea"), Color("6fb3d0"), Color("f2c878")]


## Four beds behind a low wall, and a frame above them. The panes are left out below, where the plants are looked at: sea
## glass fills the gables and a band along the roof.
static func _glasshouse(m: MeshKit) -> void:
	var paint: Color = PAINT.glasshouse
	m.stuff = "stone"
	for i in 28:
		m.part(1 + i / 14, "set")
		var side := i / 7
		var along := (i % 7 - 3) * 0.277
		var at: Vector3 = [Vector3(along, 0.10, 0.888), Vector3(0.888, 0.10, -along), Vector3(-along, 0.10, -0.888), Vector3(-0.888, 0.10, along)][side]
		m.ball(at, Vector3(0.158, 0.125, 0.085) if side % 2 == 0 else Vector3(0.085, 0.125, 0.158), m.vary([HomeKit.STONE, Color("c9b9a0"), HomeKit.DARK_STONE.lightened(0.10)][i % 3], 0.03), 9, 5, 0.03)
	m.stuff = "sand"
	m.part(2, "dig")
	m.surf(4, 4, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-0.90, 0.90, u), 0.195 + 0.012 * float((roundi(u * 4) + roundi(v * 4)) % 2), lerpf(0.90, -0.90, v)), func(_u: float, _v: float, _p: Vector3) -> Color: return Color("5b3d2d"), false, true)
	m.stuff = "wood"
	m.part(3, "post")
	var up := 1.36
	var top := 1.98
	for x: float in [-0.92, 0.92]:
		for z: float in [-0.92, 0.92]:
			m.stick(Vector3(x, 0.14, z), Vector3(x, up, z), 0.032, paint, 7)
	m.part(4, "lay")
	for z: float in [-0.92, 0.92]:
		m.stick(Vector3(-0.95, up, z), Vector3(0.95, up, z), 0.030, paint, 7)
		m.stick(Vector3(-0.92, up, z), Vector3(0, top, z), 0.030, paint, 7)
		m.stick(Vector3(0.92, up, z), Vector3(0, top, z), 0.030, paint, 7)
	for x: float in [-0.92, 0.92]:
		m.stick(Vector3(x, up, -0.92), Vector3(x, up, 0.92), 0.030, paint, 7)
	m.stick(Vector3(0, top, -0.955), Vector3(0, top, 0.955), 0.036, paint.lightened(0.12), 7)
	m.part(5, "lay")
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.31, 0.31]:
			m.stick(Vector3(x * 0.92, up, z), Vector3(0, top, z), 0.018, paint.lightened(0.08), 6)
		m.stick(Vector3(x * 0.46, (up + top) * 0.5, -0.92), Vector3(x * 0.46, (up + top) * 0.5, 0.92), 0.018, paint.lightened(0.08), 6)
	m.stuff = "smooth"
	m.part(6, "light")
	m.glow = 0.22
	var n := 0
	for side: float in [-1.0, 1.0]:  # Two rows of panes on each slope, next to the ridge.
		for i in 3:
			var from := -0.89 + 0.60 * i
			var a := Vector3(side * 0.44, lerpf(top, up, 0.44 / 0.92), from)
			var b := Vector3(side * 0.02, top - 0.014, from)
			_pane(m, a, a + Vector3(0, 0, 0.55), b + Vector3(0, 0, 0.55), b, SEA_GLASS[n % 5])
			n += 2
	for z: float in [-0.92, 0.92]:
		for side: float in [-1.0, 1.0]:
			_pane(m, Vector3(0, up + 0.03, z), Vector3(side * 0.80, up + 0.03, z), Vector3(side * 0.40, up + 0.30, z), Vector3(0, top - 0.06, z), SEA_GLASS[n % 5])
			n += 1
	m.glow = 0.0
	m.stuff = ""


## Seen from both sides.
static func _pane(m: MeshKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	var across := (b - a).cross(d - a).normalized()
	var middle := (a + b + c + d) * 0.25
	m.quad(a, b, c, d, color, middle - across)
	m.quad(a, b, c, d, color, middle + across)


static func room(thing: Dictionary) -> Vector2:
	return Vector2(SOIL.get(thing.get("id", ""), 0.0), UNDER_ROOF)


# --- Channels ---------------------------------------------------------------------------------------------------------


static func _channel_driftwood(m: MeshKit) -> void: channel(m, "driftwood", "alone", false)
static func _channel_clay(m: MeshKit) -> void: channel(m, "clay", "alone", false)
static func _channel_copper(m: MeshKit) -> void: channel(m, "copper", "alone", false)


## One length of it, as it joins its neighbours. Low enough to step over, and it lies on the ground.
static func channel(m: MeshKit, of: String, shape: String, wet: bool) -> void:
	m.stuff = _stuff(of)
	m.part(1, "set")
	if shape == "mouth":  # From the north side on, a metre long, to be made as short as it takes.
		_run(m, of, wet, func(t: float) -> Array: return [Vector3(0, 0, -t), Joins.N], 1)
		var last := SIDE.size() - 1
		m.surf(last * 2, 1, func(u: float, v: float) -> Vector3:
			var k := roundi(u * last * 2) - last
			var p: Array = SIDE[last - absi(k)]
			return Vector3(p[0] * signf(k), p[1] * (1.0 - v), -1.0), RIM[of], false, true)
		m.stuff = ""
		return
	var ways: Array = [Joins.E, Joins.W] if shape == "alone" else Joins._ways(shape)
	var long := 0.40 if shape == "alone" else 0.5
	if shape in ["alone", "straight"]:
		_run(m, of, wet, func(t: float) -> Array: return [Vector3(lerpf(-long, long, t), 0, 0), Joins.E], 4)
	elif shape == "corner":  # From the north round to the east.
		_run(m, of, wet, func(t: float) -> Array:
			var a := t * PI * 0.5
			return [Vector3(0.5 - 0.5 * cos(a), 0, -0.5 + 0.5 * sin(a)), Vector3(sin(a), 0, cos(a))], 8)
	elif shape == "end":  # Rounded off, with a full half circle.
		_run(m, of, wet, func(t: float) -> Array: return [Joins.E * lerpf(0.0, 0.5, t), Joins.E], 2)
		_wall(m, of, func(t: float) -> Array: return [Vector3.ZERO, Vector3(-sin(t * PI), 0, -cos(t * PI))], 10)
		if wet:
			m.stuff = "smooth"
			m.surf(10, 1, func(u: float, v: float) -> Vector3: return Vector3(-sin(u * PI), 0, -cos(u * PI)) * 0.122 * v + Vector3(0, 0.068, 0), func(_u: float, _v: float, _p: Vector3) -> Color: return WATER, false, true)
	else:
		for way: Vector3 in ways:
			_run(m, of, wet, func(t: float) -> Array: return [way * lerpf(MEET, 0.5, t), way], 2)
		_floor(m, 0.033, MEET, _tint(of, 6))
		if shape == "tee":
			_wall(m, of, func(t: float) -> Array: return [Joins.E * lerpf(-MEET, MEET, t), Joins.S], 2)
		if wet:
			m.stuff = "smooth"
			_floor(m, 0.068, MEET, WATER)
	m.stuff = ""


const MEET := 0.165  ## How far from the middle the arms of a crossing begin.
const SIDE := [[0.185, 0.0], [0.180, 0.082], [0.165, 0.100], [0.145, 0.100], [0.130, 0.082], [0.105, 0.040], [0.0, 0.032]]


static func _tint(of: String, i: int) -> Color:
	return RIM[of] if i in [2, 3, 4] else (BODY[of] as Color).darkened(0.20 if i > 4 else 0.0)


static func _run(m: MeshKit, of: String, wet: bool, line: Callable, steps: int) -> void:
	var last := SIDE.size() - 1
	m.surf(steps, last * 2, func(u: float, v: float) -> Vector3:
		var k := roundi(v * last * 2) - last
		var p: Array = SIDE[last - absi(k)]
		var at: Array = line.call(u)
		return at[0] + (at[1] as Vector3).cross(Vector3.UP) * p[0] * signf(k) + Vector3(0, p[1], 0),
		func(_u: float, v: float, _p: Vector3) -> Color: return _tint(of, last - absi(roundi(v * last * 2) - last)), false, true)
	if wet:
		var was := m.stuff
		m.stuff = "smooth"
		m.surf(steps, 2, func(u: float, v: float) -> Vector3:
			var at: Array = line.call(u)
			return at[0] + (at[1] as Vector3).cross(Vector3.UP) * lerpf(-0.122, 0.122, v) + Vector3(0, 0.068, 0), func(_u: float, v: float, _p: Vector3) -> Color: return WATER, false, true)
		m.stuff = was


## One wall and the floor in front of it, `to` the side that line(t) gives as [where, outwards].
static func _wall(m: MeshKit, of: String, line: Callable, steps: int) -> void:
	var last := SIDE.size() - 1
	m.surf(steps, last, func(u: float, v: float) -> Vector3:
		var p: Array = SIDE[last - roundi(v * last)]
		var at: Array = line.call(u)
		return at[0] + (at[1] as Vector3) * p[0] + Vector3(0, p[1], 0), func(_u: float, v: float, _p: Vector3) -> Color: return _tint(of, last - roundi(v * last)), false, true)


## A flat square in the middle, where channels meet.
static func _floor(m: MeshKit, high: float, half: float, color: Color) -> void:
	m.surf(1, 1, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-half, half, u), high, lerpf(half, -half, v)), func(_u: float, _v: float, _p: Vector3) -> Color: return color, false, true)
