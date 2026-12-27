extends RefCounted
## Things for the rooms in the houses. All of them can stand in the garden too. See FurnitureModels for what these constants mean.

const HEIGHT := {"wide_bed": 1.02, "wide_bed_roll": 0.26, "low_bookcase": 1.18, "wide_bookcase": 1.62, "bed": 1.02, "bed_roll": 0.26, "armchair": 0.98, "bookcase": 1.62, "stove": 1.94, "stove_off": 1.94, "floor_lamp": 1.62, "floor_lamp_off": 1.62,
	"dresser": 1.16, "mirror": 1.52}
const SEATS := {
	"wide_bed": [[Vector3(0.80, 0.73, 0.42), PI * 0.5, "lie"], [Vector3(0.80, 0.73, -0.42), PI * 0.5, "lie"]], "wide_bed_roll": [[Vector3(0.80, 0.36, 0.40), PI * 0.5, "lie"], [Vector3(0.80, 0.36, -0.40), PI * 0.5, "lie"]], "bed": [[Vector3(0.80, 0.73, 0.0), PI * 0.5, "lie"]],
	"bed_roll": [[Vector3(0.80, 0.36, 0.0), PI * 0.5, "lie"]],
	"armchair": [[Vector3(0, 0.262, 0.14), 0.0, "sit"]],
}
const LAMPS := {"stove": [Vector3(0, 0.55, 0.42), 0.75], "floor_lamp": [Vector3(0.10, 1.30, 0.05), 1.0]}
const UNDER := {"wide_bed": [1.02, 0.96, 0.80], "wide_bed_roll": [0.98, 0.90, 0.70], "low_bookcase": [0.50, 0.32, 0.80], "wide_bookcase": [1.0, 0.32, 0.80], "bed": [1.02, 0.50, 0.80], "bed_roll": [0.98, 0.46, 0.70], "armchair": [0.50, 0.48, 0.80], "bookcase": [0.50, 0.32, 0.80], "stove": [0.46, 0.44, 0.80],
	"floor_lamp": [0.30, 0.30, 0.75], "dresser": [0.50, 0.36, 0.80], "mirror": [0.44, 0.30, 0.75]}
const TOUCH := {"wide_bed": [Vector3(-0.6, 0.55, -0.4), Vector3(-0.6, 0.55, 0.4), Vector3(0, 0.5, 0), Vector3(0.6, 0.5, -0.4), Vector3(0.6, 0.5, 0.4)], "wide_bed_roll": [Vector3(-0.6, 0.2, -0.4), Vector3(-0.6, 0.2, 0.4), Vector3(0, 0.2, 0), Vector3(0.6, 0.2, -0.4), Vector3(0.6, 0.2, 0.4)], "low_bookcase": [Vector3(0, 0.35, 0), Vector3(0, 0.8, 0)], "wide_bookcase": [Vector3(-0.45, 0.45, 0), Vector3(0.45, 0.45, 0), Vector3(-0.45, 1.1, 0), Vector3(0.45, 1.1, 0), Vector3(0, 0.8, 0)], "bed": [Vector3(-0.6, 0.55, 0), Vector3(0, 0.5, 0), Vector3(0.6, 0.5, 0)], "bed_roll": [Vector3(-0.6, 0.2, 0), Vector3(0, 0.2, 0), Vector3(0.6, 0.2, 0)],
	"bookcase": [Vector3(0, 0.4, 0), Vector3(0, 0.85, 0), Vector3(0, 1.3, 0)], "stove": [Vector3(0, 0.45, 0), Vector3(0, 0.9, 0)],
	"floor_lamp": [Vector3(0.10, 1.35, 0), Vector3(0, 0.6, 0)], "mirror": [Vector3(0, 0.95, 0), Vector3(0, 0.4, 0)]}
const PAINT := {"wide_bed": HomeKit.CORAL, "wide_bed_roll": HomeKit.SEA, "bed": HomeKit.CORAL, "bed_roll": HomeKit.SEA, "armchair": HomeKit.CORAL, "floor_lamp": HomeKit.GOLD, "floor_lamp_off": HomeKit.GOLD}
const MATTER := {"wide_bed": "wood", "wide_bed_roll": "cloth", "low_bookcase": "wood", "wide_bookcase": "wood", "bed": "wood", "bed_roll": "cloth", "armchair": "cloth", "bookcase": "wood", "stove": "stone", "floor_lamp": "wood", "dresser": "wood", "mirror": "wood"}
const STARTS_OFF := {"stove": true}
const KETTLE := Vector3(0.07, 1.02, 0.09)  ## The top of the one on the stove, where food goes in and steam comes out.
const HONEY := Color("c98f55")


static func state(thing: Dictionary, sim: Sim) -> String:
	return Blankets.code_on(sim, int(thing.get("uid", 0))) if thing.id in Blankets.BEDS else ""


static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	if thing.id in Blankets.BEDS:
		BlanketModels.dress(node, thing, look, sim)


## A bed whose quilt is in the wash stands there without it.
static func drawn(thing: Dictionary, sim: Sim) -> String:
	return Linen.drawn(sim, thing, ObjectModels.shown_as(thing.id, sim.is_on(thing)))


## A rounded box: how it is wide, high and deep, standing on `at`. `square` is how nearly it is a box.
static func _loaf(m: MeshKit, at: Vector3, size: Vector3, color: Variant, square := 5.0, nu := 20, nv := 8) -> void:
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var b := (v - 0.5) * PI
		var k := pow(pow(absf(cos(a)), square) + pow(absf(sin(a)), square), -1.0 / square)
		var up := signf(sin(b)) * pow(absf(sin(b)), 0.45)
		var out := pow(maxf(cos(b), 0.0), 0.32)
		return at + Vector3(cos(a) * k * out * size.x * 0.5, (up + 1.0) * size.y * 0.5, sin(a) * k * out * size.z * 0.5), color, true)


# --- To lie and sit on --------------------------------------------------------------------------------------------------


## Turned posts, a round headboard, a fat mattress and a quilt that hangs down over the sides.
static func _bed(m: MeshKit) -> void:
	_bed_of(m, 0.40, [0.0])


static func _wide_bed(m: MeshKit) -> void:
	_bed_of(m, 0.84, [-0.42, 0.42])


static func _bed_bare(m: MeshKit) -> void:
	_bed_of(m, 0.40, [0.0], false)


static func _wide_bed_bare(m: MeshKit) -> void:
	_bed_of(m, 0.84, [-0.42, 0.42], false)


## A bed with its posts `half` to each side, and a pillow at each of `pillows`.
static func _bed_of(m: MeshKit, half: float, pillows: Array, made := true) -> void:
	m.part(1, "post")
	for x: float in [-0.90, 0.90]:
		for z: float in [-half, half]:
			var tall := 0.92 if x < 0.0 else 0.60
			m.tube([Vector3(x, 0, z), Vector3(x, 0.06, z), Vector3(x, 0.14, z), Vector3(x, tall - 0.10, z), Vector3(x, tall - 0.05, z)], [0.035, 0.055, 0.042, 0.042, 0.030], HONEY, 7, 5)
			m.ball(Vector3(x, tall, z), 0.058, HONEY.lightened(0.08), 9, 6)
	m.part(2, "lay")
	for z: float in [-half, half]:
		m.box(Vector3(0, 0.27, z), Vector3(1.78, 0.13, 0.05), HONEY.darkened(0.06), Vector3.ZERO, 0.004)
	_board(m, -0.90, 0.88, 0.34, HONEY, half * 2.0 - 0.04)
	_board(m, 0.90, 0.52, 0.30, HONEY, half * 2.0 - 0.04)
	m.part(3, "drape")
	_loaf(m, Vector3(-0.01, 0.27, 0), Vector3(1.76, 0.23, half * 2.0 - 0.02), HomeKit.CANVAS, 5.0 if half < 0.5 else 9.0, 20 if half < 0.5 else 18)
	m.part(4, "hang")
	for z: float in pillows:
		HomeKit.cushion(m, Vector3(-0.66, 0.475, z), Vector3(0.36, 0.13, 0.62), Color("fbf3e2"), Color("dcc9a4"))
	if not made:
		return
	m.part(5, "drape")
	_quilt(m, Vector3(0.19, 0.505, 0), 1.36, half + 0.03, 0.20, HomeKit.CORAL)
	m.box(Vector3(-0.475, 0.517, 0), Vector3(0.13, 0.030, half * 2.0), Color("fbf3e2"), Vector3.ZERO, 0.004)  # The sheet, turned down.


## A board across the bed at `x`, its top a shallow arch.
static func _board(m: MeshKit, x: float, high: float, low: float, color: Color, wide := 0.76) -> void:
	for s: float in [-1.0, 1.0]:
		m.surf(8, 1, func(u: float, v: float) -> Vector3:
			var z := (u - 0.5) * wide
			return Vector3(x + s * 0.024, lerpf(low, high - 0.30 * pow(absf(u - 0.5) * 2.0, 2.4), v), z * s), color)
	m.tube(range(11).map(func(i: int) -> Vector3: return Vector3(x, high - 0.30 * pow(absf(i / 10.0 - 0.5) * 2.0, 2.4), (i / 10.0 - 0.5) * wide)), range(11).map(func(_i: int) -> float: return 0.036), color.lightened(0.10), 6, 10)


## A quilt lying over something, `long` by twice `half`, falling `drop` down each side to a scalloped hem. Diamonds in cream.
static func _quilt(m: MeshKit, at: Vector3, long: float, half: float, drop: float, color: Color) -> void:
	m.surf(32, 22, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * long
		var t := (v - 0.5) * 2.0
		var over := absf(t)
		var hem := 0.022 * absf(sin(u * PI * 9.0))
		var y := 0.030 + 0.012 * sin(u * PI * 9.0) * sin(v * PI * 8.0)
		var z := t / 0.66 * (half - 0.03)
		if over > 0.66:
			var k := (over - 0.66) / 0.34
			y -= (drop - hem) * (1.0 - pow(1.0 - k, 1.7)) * (0.55 + 0.45 * k)
			z = signf(t) * (half - 0.03 + 0.045 * sqrt(k))
		if u > 0.94:  # Tucked in at the foot.
			y -= 0.05 * (u - 0.94) / 0.06
		return at + Vector3(x, y, z), func(u: float, v: float, _p: Vector3) -> Color:
			var a := absf(fposmod(u * 6.0, 1.0) - 0.5)
			var b := absf(fposmod(v * 5.0, 1.0) - 0.5)
			if v < 0.07 or v > 0.93:
				return HomeKit.CREAM
			return HomeKit.CREAM if a + b < 0.24 else (HomeKit.GOLD if a + b > 0.80 else color), false, true)
	m.surf(6, 6, func(u: float, v: float) -> Vector3:  # The fold at the foot, seen from the end.
		return at + Vector3(long * 0.5 - 0.004, -0.02 - 0.10 * u, (v - 0.5) * 2.0 * half * 0.95), color)


static func _bed_roll_bare(m: MeshKit) -> void:
	_bed_roll(m, false)


static func _wide_bed_roll_bare(m: MeshKit) -> void:
	_wide_bed_roll(m, false)


## A thin mattress rolled out on the floor, with its own small pillow and one end still curled up.
static func _bed_roll(m: MeshKit, made := true) -> void:
	m.part(1, "drape")
	_loaf(m, Vector3(-0.02, 0.0, 0), Vector3(1.78, 0.13, 0.74), HomeKit.CANVAS)
	if made:
		m.part(2, "drape")
		_quilt(m, Vector3(0.17, 0.115, 0), 1.30, 0.38, 0.09, HomeKit.SEA)
	m.part(3, "hang")
	HomeKit.cushion(m, Vector3(-0.66, 0.115, 0), Vector3(0.32, 0.12, 0.54), Color("fbf3e2"), Color("dcc9a4"))


static func _wide_bed_roll(m: MeshKit, made := true) -> void:
	m.part(1, "drape")
	_loaf(m, Vector3(-0.02, 0.0, 0), Vector3(1.78, 0.13, 1.60), HomeKit.CANVAS, 9.0, 32)
	if made:
		m.part(2, "drape")
		_quilt(m, Vector3(0.17, 0.115, 0), 1.30, 0.80, 0.09, HomeKit.SEA)
	m.part(3, "hang")
	for z: float in [-0.40, 0.40]:
		HomeKit.cushion(m, Vector3(-0.66, 0.115, z), Vector3(0.32, 0.12, 0.60), Color("fbf3e2"), Color("dcc9a4"))


## A tub of a chair: one round back that runs forward into fat arms, and a cushion you don't get up from.
static func _armchair(m: MeshKit) -> void:
	var cloth := HomeKit.CORAL
	m.part(1, "post")
	for x: float in [-0.27, 0.27]:
		for z: float in [-0.25, 0.27]:
			m.tube([Vector3(x, 0.0, z), Vector3(x * 0.95, 0.13, z * 0.95)], [0.030, 0.045], HomeKit.DARK_WOOD, 8, 2)
	m.stuff = "cloth"
	m.part(2, "shape")
	_loaf(m, Vector3(0, 0.11, 0.0), Vector3(0.88, 0.22, 0.82), cloth.darkened(0.10), 4.0, 18, 7)
	m.part(3, "shape")
	# Round from the front of one arm, behind, to the front of the other.
	m.surf(22, 10, func(u: float, v: float) -> Vector3:
		var a := lerpf(-0.30, PI + 0.30, u)
		var back := smoothstep(0.35, 1.0, sin(a))
		var tall := lerpf(0.21, 0.74, back)
		var ring := v * TAU
		var thick := 0.074 + 0.012 * back
		var y := 0.24 + tall * 0.5 + (tall * 0.5) * signf(sin(ring)) * pow(absf(sin(ring)), 0.6)
		var lean := 0.03 * back * (y - 0.3)
		var r := 0.390 + thick * signf(cos(ring)) * pow(absf(cos(ring)), 0.7) + lean
		return Vector3(cos(a) * r * 1.02, y, -sin(a) * r * 0.98 + 0.02), func(u: float, v: float, _p: Vector3) -> Color:
			return cloth.lightened(0.05 * maxf(0.0, sin(v * TAU))), false, false)
	m.stuff = ""
	for s: float in [-1.0, 1.0]:  # The ends of the arms.
		var a := -0.30 if s > 0.0 else PI + 0.30
		m.ball(Vector3(cos(a) * 0.390 * 1.02, 0.345, -sin(a) * 0.390 * 0.98 + 0.02), Vector3(0.080, 0.108, 0.060), cloth.lightened(0.04), 9, 6)
		m.ball(Vector3(cos(a) * 0.390 * 1.02, 0.355, -sin(a) * 0.390 * 0.98 + 0.080), Vector3(0.026, 0.026, 0.012), HomeKit.GOLD, 8, 5)
	m.part(4, "hang")
	HomeKit.cushion(m, Vector3(0, 0.33, 0.05), Vector3(0.60, 0.14, 0.62), HomeKit.CREAM, HomeKit.GOLD)
	for p: Vector2 in [Vector2(-0.13, 0.78), Vector2(0.13, 0.78), Vector2(0.0, 0.64)]:  # Buttons in the back.
		m.ball(Vector3(p.x, p.y, -0.285 + absf(p.x) * 0.20), Vector3(0.022, 0.022, 0.014), HomeKit.GOLD, 7, 5)


# --- To light -------------------------------------------------------------------------------------------------------------


static func _stove(m: MeshKit) -> void:
	_pot_belly(m, true)


static func _stove_off(m: MeshKit) -> void:
	_pot_belly(m, false)


## A round-bellied stove of green glazed clay with brass bands, a door with a window in it, a kettle and a pipe.
static func _pot_belly(m: MeshKit, lit: bool) -> void:
	var glaze := Color("2f7f74")
	m.part(1, "set")
	m.ball(Vector3(0, 0.02, 0.02), Vector3(0.45, 0.045, 0.43), HomeKit.STONE, 14, 4, 0.04)
	for i in 3:
		var a := i * TAU / 3.0 + PI / 6.0
		m.tube([Vector3(cos(a) * 0.30, 0.03, sin(a) * 0.30), Vector3(cos(a) * 0.29, 0.10, sin(a) * 0.29), Vector3(cos(a) * 0.22, 0.22, sin(a) * 0.22)], [0.050, 0.034, 0.045], HomeKit.IRON, 6, 3)
	m.part(2, "shape")
	HomeKit.turned(m, Vector3(0, 0.18, 0), [[0.0, 0.0], [0.0, 0.22], [0.18, 0.355], [0.32, 0.365], [0.46, 0.32], [0.58, 0.25], [0.62, 0.27], [0.66, 0.27], [0.68, 0.24], [0.68, 0.0]], func(_u: float, v: float, p: Vector3) -> Color:
		return glaze.lightened(0.10 * sin(p.y * 6.0)).lerp(Color("8fd0b4"), 0.35 * smoothstep(0.55, 0.62, v) * (1.0 - smoothstep(0.62, 0.75, v))), 22)
	for band: Array in [[0.255, 0.312], [0.745, 0.272]]:
		m.tube(range(19).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 18.0) * band[1], band[0], sin(i * TAU / 18.0) * band[1])), range(19).map(func(_i: int) -> float: return 0.016), HomeKit.BRASS, 4, 18)
	m.part(3, "hang")
	# The door, and the fire behind its bars.
	m.tube(range(21).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 20.0) * 0.165, 0.48 + sin(i * TAU / 20.0) * 0.145, 0.345 - 0.10 * pow(cos(i * TAU / 20.0), 2.0) * 0.45)), range(21).map(func(_i: int) -> float: return 0.028), HomeKit.BRASS, 5, 18)
	m.glow = 1.0 if lit else 0.0
	m.surf(14, 4, func(u: float, v: float) -> Vector3:
		var r := 1.0 - v
		return Vector3(cos(u * TAU) * 0.160 * r, 0.48 + sin(u * TAU) * 0.140 * r, 0.350 + 0.012 * v - 0.045 * pow(cos(u * TAU) * r, 2.0)), func(u: float, v: float, p: Vector3) -> Color:
			if not lit:
				return Color("3a3038")
			return Color("ff7a2e").lerp(Color("ffe08a"), clampf(v * 0.9 + (0.46 - p.y) * 2.2, 0.0, 1.0)), true, true)
	m.glow = 0.0
	for x: float in [-0.075, 0.0, 0.075]:
		m.stick(Vector3(x, 0.36, 0.362), Vector3(x, 0.60, 0.362), 0.011, HomeKit.IRON, 5)
	m.ball(Vector3(0.205, 0.48, 0.325), Vector3(0.026, 0.026, 0.026), Color("f2e4c6"), 8, 6)
	m.part(4, "post")
	m.tube([Vector3(0, 0.84, -0.12), Vector3(0, 1.35, -0.12), Vector3(0, 1.80, -0.12)], [0.075, 0.072, 0.072], HomeKit.IRON.lightened(0.06), 10, 2)
	for y: float in [0.90, 1.36]:
		m.tube([Vector3(0, y, -0.12), Vector3(0, y + 0.045, -0.12)], [0.092, 0.092], HomeKit.BRASS, 10, 1)
	HomeKit.turned(m, Vector3(0, 1.80, -0.12), [[0.0, 0.0], [0.0, 0.13], [0.03, 0.135], [0.13, 0.03], [0.14, 0.0]], HomeKit.IRON.lightened(0.10), 10)
	m.part(5, "hang")
	var kettle := Color("e9b44c")
	HomeKit.turned(m, Vector3(0.07, 0.86, 0.09), [[0.0, 0.0], [0.0, 0.09], [0.05, 0.115], [0.11, 0.095], [0.145, 0.045], [0.15, 0.0]], kettle, 12)
	m.ball(Vector3(0.07, 1.02, 0.09), 0.020, HomeKit.IRON, 7, 5)
	m.tube([Vector3(0.16, 0.91, 0.12), Vector3(0.215, 0.95, 0.14), Vector3(0.235, 0.995, 0.145)], [0.026, 0.018, 0.013], kettle, 7, 4)
	m.tube([Vector3(-0.02, 0.96, 0.09), Vector3(0.0, 1.07, 0.09), Vector3(0.07, 1.10, 0.09), Vector3(0.14, 1.07, 0.09), Vector3(0.16, 0.96, 0.09)], [0.010, 0.012, 0.013, 0.012, 0.010], HomeKit.DARK_WOOD, 5, 7)


static func _floor_lamp(m: MeshKit) -> void:
	_tall_lamp(m, true)


static func _floor_lamp_off(m: MeshKit) -> void:
	_tall_lamp(m, false)


## A crooked piece of driftwood that leans out at the top, with a pleated shade hung from its end.
static func _tall_lamp(m: MeshKit, lit: bool) -> void:
	m.part(1, "set")
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.23], [0.03, 0.25], [0.07, 0.21], [0.10, 0.09], [0.11, 0.0]], HomeKit.STONE, 18)
	m.part(2, "post")
	m.tube([Vector3(-0.02, 0.06, 0), Vector3(-0.07, 0.45, 0.01), Vector3(-0.03, 0.85, -0.02), Vector3(-0.09, 1.25, 0), Vector3(-0.03, 1.52, 0), Vector3(0.10, 1.575, 0)], [0.050, 0.042, 0.038, 0.034, 0.030, 0.022], HomeKit.PALE_WOOD, 8, 18)
	m.tube([Vector3(-0.05, 0.66, 0), Vector3(-0.13, 0.76, 0.03), Vector3(-0.15, 0.86, 0.03)], [0.022, 0.016, 0.010], HomeKit.PALE_WOOD.darkened(0.06), 6, 5)
	HomeKit.binding(m, Vector3(-0.032, 1.50, 0), 0.038, 0.07, 3)
	m.part(3, "light")
	m.stick(Vector3(0.10, 1.575, 0), Vector3(0.10, 1.46, 0), 0.008, HomeKit.ROPE, 5)
	var shade := HomeKit.GOLD
	for inner in 2:  # Its inside is seen from below.
		m.glow = (0.62 if inner == 0 else 1.0) if lit else 0.0
		m.surf(40, 4, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var pleat := 1.0 + 0.030 * cos(a * 20.0) * (0.3 + 0.7 * (1.0 - v))
			var r := lerpf(0.255, 0.105, pow(v, 0.85)) * pleat - 0.008 * inner
			return Vector3(0.10 + cos(a) * r, 1.17 + 0.30 * v + 0.010 * cos(a * 20.0) * (1.0 - v), sin(a) * r), func(u: float, v: float, _p: Vector3) -> Color:
				if inner == 1:
					return Color("fff0c0") if lit else Color("d8c49a")
				if v < 0.10:
					return HomeKit.CREAM
				return shade, true, inner == 0)
	m.glow = 0.0
	if lit:
		HomeKit.flame(m, Vector3(0.10, 1.20, 0), 0.10)
	m.tube([Vector3(0.10, 1.465, 0), Vector3(0.10, 1.485, 0)], [0.108, 0.06], HomeKit.DARK_WOOD, 14, 1)


# --- To keep things in ----------------------------------------------------------------------------------------------------


## Three shelves under a round top, full of books that somebody has read.
static func _bookcase(m: MeshKit) -> void:
	_books(m, 0.41, 3)


static func _low_bookcase(m: MeshKit) -> void:
	_books(m, 0.41, 2)


static func _wide_bookcase(m: MeshKit) -> void:
	_books(m, 0.90, 3)


## `half` is half of how wide it is inside, and `rows` how many shelves it has.
static func _books(m: MeshKit, half: float, rows: int) -> void:
	var up := 0.44 * (rows - 3)  # How much higher the top is than with three.
	var wood := HONEY.darkened(0.08)
	m.part(1, "post")
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * (half + 0.015), 0.70 + up * 0.5, 0), Vector3(0.06, 1.40 + up, 0.36), wood, Vector3.ZERO, 0.004)
		m.ball(Vector3(s * (half - 0.03), 0.03, 0.12), Vector3(0.07, 0.05, 0.07), wood.darkened(0.2), 9, 5)
	m.box(Vector3(0, 0.72 + up * 0.5, -0.165), Vector3(half * 2.0, 1.36 + up, 0.03), wood.darkened(0.30), Vector3.ZERO, 0.002)
	m.part(2, "lay")
	for y: float in [0.09, 0.53, 0.97].slice(0, rows):
		m.box(Vector3(0, y, 0.0), Vector3(half * 2.0, 0.045, 0.34), wood.lightened(0.05), Vector3.ZERO, 0.003)
	m.tube(range(13).map(func(i: int) -> Vector3: return Vector3((i / 12.0 - 0.5) * (half * 2.0 + 0.12), 1.40 + up + 0.10 * (1.0 - pow(absf(i / 6.0 - 1.0), 2.2)), 0)), range(13).map(func(_i: int) -> float: return 0.05), wood.lightened(0.08), 8, 14)
	m.box(Vector3(0, 1.385 + up, 0), Vector3(half * 2.0 + 0.08, 0.05, 0.38), wood.lightened(0.08), Vector3.ZERO, 0.003)
	var tones := [HomeKit.CORAL, HomeKit.SEA.darkened(0.12), HomeKit.GOLD, Color("4f7a5c"), HomeKit.PLUM, HomeKit.CREAM, Color("3f6f92")]
	for row in rows:
		m.part(3 + row, "hang")
		var x := 0.035 - half
		var i := 0
		var stop: float = [half - 0.05, half - 0.28, half - 0.05][row]
		while x < stop:
			var thick := m.rng.randf_range(0.045, 0.078)
			var tall := m.rng.randf_range(0.25, 0.345)
			if x + thick > stop + 0.02:
				break
			var lean := -0.20 if i % 9 == [5, 3, 4][row] else 0.0
			var y: float = [0.1125, 0.5525, 0.9925][row]
			var at := Vector3(x + thick * 0.5 + (0.028 if lean != 0.0 else 0.0), y + tall * 0.5, 0.02 + m.rng.randf_range(-0.015, 0.02))
			var tone: Color = m.vary(tones[(i * 3 + row * 2) % 7], 0.03)
			m.box(at, Vector3(thick * 0.93, tall, 0.235), tone, Vector3(0, 0, lean), 0.003)
			m.box(at + Vector3(0, tall * 0.28, 0.1185).rotated(Vector3.BACK, lean), Vector3(thick * 0.94, 0.022, 0.006), HomeKit.CREAM, Vector3(0, 0, lean), 0.0)
			x += thick + (0.062 if lean != 0.0 else 0.003)
			i += 1
	# A shell keeps the middle row from falling over.
	m.ball(Vector3(half - 0.14, 0.635, 0.04), Vector3(0.105, 0.085, 0.09), Color("f0c0a4"), 14, 9)
	m.ball(Vector3(half - 0.055, 0.62, 0.04), Vector3(0.04, 0.05, 0.05), Color("e58f74"), 9, 7)
	m.ball(Vector3(half - 0.17, 0.625, 0.10), Vector3(0.055, 0.045, 0.045), Color("f9e6d0"), 9, 6)


## Three deep drawers with a bowed front, and a sleeve that doesn't want to be put away.
static func _dresser(m: MeshKit) -> void:
	var paint := Color("6f9fa6")
	var bow := func(x: float) -> float: return 0.25 + 0.055 * (1.0 - pow(absf(x) / 0.44, 2.0))
	m.part(1, "set")
	for x: float in [-0.36, 0.36]:
		for z: float in [-0.20, 0.19]:
			m.ball(Vector3(x, 0.05, z), Vector3(0.055, 0.06, 0.055), HONEY, 7, 5)
	m.box(Vector3(0, 0.47, -0.045), Vector3(0.86, 0.80, 0.42), paint.darkened(0.08), Vector3.ZERO, 0.006)
	m.part(2, "lay")
	for row in 3:
		var y := 0.20 + row * 0.262
		m.surf(10, 5, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * 0.80
			var edge := pow(maxf(absf(u - 0.5) * 2.0, absf(v - 0.5) * 2.0), 8.0)
			return Vector3(x, y + (v - 0.5) * 0.235, bow.call(x) - 0.035 * edge), m.vary(paint.lightened(0.07), 0.02))
		for x: float in [-0.20, 0.20]:
			m.ball(Vector3(x, y, bow.call(x) + 0.018), 0.036, HomeKit.CREAM, 8, 5)
	m.part(3, "lay")
	m.surf(20, 5, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := pow(pow(absf(cos(a)), 6.0) + pow(absf(sin(a)), 6.0), -1.0 / 6.0)
		var r: float = [0.0, 0.97, 1.0, 1.0, 0.97, 0.0][int(v * 5.0 + 0.5)]
		return Vector3(cos(a) * k * 0.465 * r, [0.93, 0.93, 0.915, 0.89, 0.875, 0.875][int(v * 5.0 + 0.5)], sin(a) * k * 0.295 * r + 0.012), HONEY, true, false)
	m.part(4, "hang")
	var sleeve := HomeKit.CORAL
	m.tube([Vector3(0.20, 0.585, 0.24), Vector3(0.21, 0.605, 0.325), Vector3(0.225, 0.53, 0.355), Vector3(0.23, 0.42, 0.345)], [0.050, 0.056, 0.055, 0.066], sleeve, 8, 6)
	m.tube([Vector3(0.23, 0.43, 0.345), Vector3(0.231, 0.395, 0.345)], [0.072, 0.072], HomeKit.CREAM, 9, 1)
	m.part(5, "hang")
	HomeKit.turned(m, Vector3(-0.20, 0.93, 0.0), [[0.0, 0.0], [0.0, 0.06], [0.02, 0.07], [0.10, 0.14], [0.12, 0.145], [0.11, 0.12], [0.04, 0.06], [0.03, 0.0]], HomeKit.CREAM, 12)
	HomeKit.turned(m, Vector3(-0.20, 0.955, 0.0), [[0.0, 0.0], [0.02, 0.055], [0.12, 0.058], [0.15, 0.045], [0.20, 0.050], [0.22, 0.062], [0.215, 0.045], [0.14, 0.03], [0.14, 0.0]], Color("3f7f92"), 10)
	for i in 3:
		m.ball(Vector3(0.12 + i * 0.09, 0.955, 0.03 - 0.05 * (i % 2)), Vector3(0.040, 0.030, 0.036), [Color("f3e6c4"), Color("ef9a78"), Color("9fc7b4")][i], 9, 6)


## A tall oval of polished tin in a frame that tips, on two bent feet.
static func _mirror(m: MeshKit) -> void:
	var wood := HONEY.darkened(0.05)
	m.part(1, "post")
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.41, 0.03, 0.24), Vector3(s * 0.41, 0.09, 0.10), Vector3(s * 0.41, 0.09, -0.10), Vector3(s * 0.41, 0.03, -0.24)], [0.040, 0.036, 0.036, 0.040], wood.darkened(0.12), 6, 7)
		m.tube([Vector3(s * 0.41, 0.08, 0), Vector3(s * 0.41, 0.60, 0), Vector3(s * 0.41, 1.02, 0)], [0.040, 0.030, 0.026], wood, 7, 4)
		m.ball(Vector3(s * 0.41, 1.06, 0), 0.048, HomeKit.BRASS, 8, 5)
		m.ball(Vector3(s * 0.375, 0.86, 0), Vector3(0.045, 0.036, 0.036), HomeKit.BRASS, 9, 6)
	m.tube([Vector3(-0.41, 0.20, 0), Vector3(0, 0.17, 0), Vector3(0.41, 0.20, 0)], [0.024, 0.030, 0.024], wood.darkened(0.12), 7, 8)
	var tip := Basis(Vector3.RIGHT, -0.09)
	var mid := Vector3(0, 0.88, 0)
	m.part(2, "set")
	m.tube(range(33).map(func(i: int) -> Vector3: return mid + tip * Vector3(cos(i * TAU / 32.0) * 0.315, sin(i * TAU / 32.0) * 0.585, 0)), range(33).map(func(_i: int) -> float: return 0.046), wood.lightened(0.06), 7, 32)
	m.surf(28, 2, func(u: float, v: float) -> Vector3:  # Its back.
		return mid + tip * Vector3(cos(u * TAU) * 0.31 * v, sin(u * TAU) * 0.58 * v, -0.022), wood.darkened(0.22), true, true)
	m.part(3, "light")
	m.glow = -2.6  # Clear, without the flecks of the glaze.
	m.surf(24, 7, func(u: float, v: float) -> Vector3:
		return mid + tip * Vector3(cos(u * TAU) * 0.30 * (1.0 - v), sin(u * TAU) * 0.57 * (1.0 - v), 0.016), func(_u: float, _v: float, p: Vector3) -> Color:
			var slant := p.x * 0.9 + (p.y - 0.88)
			var c := Color("8fc3cf").lerp(Color("cfe8e6"), clampf(0.5 + slant * 0.8, 0.0, 1.0))
			return Color("f4fbf6") if absf(slant - 0.16) < 0.055 or absf(slant - 0.30) < 0.022 else c, true, true)
	m.glow = 0.0
	m.part(4, "hang")
	_shell_top(m, mid + tip * Vector3(0, 0.60, 0.0))


static func _shell_top(m: MeshKit, at: Vector3) -> void:
	for i in 5:
		var a := lerpf(0.5, PI - 0.5, i / 4.0)
		m.ball(at + Vector3(cos(a) * 0.065, sin(a) * 0.035 - 0.01, 0.028), Vector3(0.030, 0.034, 0.024), HomeKit.CREAM.lerp(HomeKit.CORAL, 0.25 * (i % 2)), 7, 4)
