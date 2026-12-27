extends RefCounted
## The storehouse, the machines and what is made of planks and bricks. The rules are in core/refine.gd. See FurnitureModels
## for what these constants mean.

const HEIGHT := {"storehouse": 2.12, "saw_bench": 1.84, "kiln": 1.90, "pergola": 2.28, "brick_arch": 2.26, "brick_arch_off": 2.26, "tiled_pool": 0.46, "brick_path": 0.055}
const SEATS := {
	"pergola": [[Vector3(-0.85, 0.18, 0.0), PI * 0.5, "sit"], [Vector3(0.85, 0.18, 0.0), -PI * 0.5, "sit"]],
	"tiled_pool": [[Vector3(0, 0.17, 0.74), PI, "sit"], [Vector3(0, 0.17, -0.74), 0.0, "sit"]],
}
const UNDER := {"storehouse": [1.10, 0.94, 0.80], "saw_bench": [0.96, 0.44, 0.62], "kiln": [0.62, 0.60, 0.85],
	"pergola": [[0.0, 0.0, 1.45, 0.95, 0.34], [-1.10, 0.0, 0.34, 0.72, 0.66], [1.10, 0.0, 0.34, 0.72, 0.66]],
	"brick_arch": [[-1.05, 0.0, 0.46, 0.42, 0.82], [1.05, 0.0, 0.46, 0.42, 0.82]], "tiled_pool": [1.06, 1.06, 0.80], "brick_path": [0.62, 0.62, 0.35]}
const TOUCH := {
	"storehouse": [Vector3(-0.6, 0.5, 0.2), Vector3(0.6, 0.5, 0.2), Vector3(-0.6, 1.3, 0), Vector3(0.6, 1.3, 0), Vector3(0, 1.8, 0), Vector3(0, 0.9, 0)],
	"saw_bench": [Vector3(-0.6, 0.5, 0), Vector3(0.6, 0.5, 0), Vector3(0, 0.9, 0), Vector3(0, 1.5, 0)],
	"kiln": [Vector3(0, 0.45, 0.2), Vector3(0, 0.9, 0), Vector3(0, 1.45, 0)],
	"pergola": [Vector3(-1.0, 0.5, 0), Vector3(1.0, 0.5, 0), Vector3(-1.1, 1.2, 0), Vector3(1.1, 1.2, 0)],
	"brick_arch": [Vector3(-1.05, 0.5, 0), Vector3(1.05, 0.5, 0), Vector3(-0.95, 1.3, 0), Vector3(0.95, 1.3, 0), Vector3(0, 1.75, 0)],
	"tiled_pool": [Vector3(0, 0.3, 0), Vector3(0, 0.3, 0.85), Vector3(0, 0.3, -0.85), Vector3(0.85, 0.3, 0), Vector3(-0.85, 0.3, 0)]}
const PAINT := {"storehouse": ROOF, "saw_bench": HomeKit.CORAL, "kiln": Color("e6c49a"), "pergola": Color("6fa58f"), "brick_arch": Color("3f8f98"), "tiled_pool": Color("3f8f98")}
const MATTER := {"storehouse": "wood", "saw_bench": "wood", "kiln": "stone", "pergola": "wood", "brick_arch": "stone", "tiled_pool": "stone", "brick_path": "stone"}
const MOVES := {"saw_bench": {"saw": Vector3(0, 1.70, 0)}}
const LAMPS := {"brick_arch": [Vector3(0, 1.50, 0.0), 0.85]}
const WATER := {"tiled_pool": 0.33}

const ROOF := Color("4f8f94")
const WOOD := Color("a98a66")
const DARK := Color("7f624c")
const PLANK := Color("d8b27a")
const BRICK := Color("c9714f")
const MORTAR := Color("e2cfb0")
const FULL := 4  ## How many heights each pile on the shelves has.
const PILES := ["driftwood", "stone", "fibre", "planks", "bricks", "clay"]  ## What is seen on them, in the order state() has it.
const STEPS := [1, 12, 40, 100]  ## So much of it makes the first, second, third and fourth height.
const MOUTH := Vector3(0, 0.42, 0.435)  ## Of the kiln.
const TOP := Vector3(0, 1.94, 0)  ## Where its smoke comes out.

static var _shelves := {}


# --- What they have in them -------------------------------------------------------------------------------------------


static func state(thing: Dictionary, sim: Sim) -> String:
	if thing.id == "storehouse":
		return "".join(PILES.map(func(m: String) -> String: return str(height_of(int(sim.state.get("bag", {}).get("materials", {}).get(m, 0))))))
	if Refine.is_machine(thing.id):
		var n := Refine.load_of(thing)
		return "" if n == 0 else "%d%s" % [ceili(n / 2.0), "done" if Refine.is_done(sim, thing, float(sim.state.get("last_seen_utc", 0.0))) else "on"]
	return ""


static func height_of(count: int) -> int:
	return STEPS.filter(func(least: int) -> bool: return count >= least).size()


static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	var now := state(thing, sim)
	if now == "" or now == "000000":
		return
	var key: String = thing.id + now
	if not _shelves.has(key):
		var m := MeshKit.new(9)
		match thing.id:
			"storehouse":
				for i in PILES.size():
					_pile(m, PILES[i], now[i].to_int())
			"saw_bench": _on_the_saw(m, now[0].to_int(), now.ends_with("done"))
			"kiln": _at_the_kiln(m, now[0].to_int(), now.ends_with("done"))
		_shelves[key] = m.mesh()
	look.put_mesh(_shelves[key], node, Vector3.ZERO, false)


## A little of what is made, for the satchel and for what flies into it.
static func pile(of: String) -> Mesh:
	if not _shelves.has(of):
		var m := MeshKit.new(5)
		if of == "planks":
			m.stuff = "boards"
			for i in 5:
				m.box(Vector3(0.05 * (i % 2) - 0.02, 0.03 + (i / 2) * 0.062, -0.10 + 0.20 * (i % 2)) if i < 4 else Vector3(0.0, 0.158, 0.02), Vector3(0.78, 0.055, 0.185), m.vary(PLANK, 0.07), Vector3(0, 0.05 * (i % 3 - 1) if i < 4 else 0.24, 0), 0.006)
		else:
			m.stuff = "clay"
			for i in 5:
				m.box([Vector3(-0.17, 0.07, -0.08), Vector3(0.17, 0.07, -0.05), Vector3(0.0, 0.07, 0.17), Vector3(-0.03, 0.212, -0.04), Vector3(0.20, 0.06, 0.24)][i], Vector3(0.30, 0.135, 0.165), m.vary(BRICK, 0.09), Vector3(0, [0.1, -0.08, 0.04, 0.55, 0.9][i], 0), 0.010)
		m.stuff = ""
		_shelves[of] = m.mesh()
	return _shelves[of]


static func _pile(m: MeshKit, of: String, high: int) -> void:
	if high == 0:
		return
	match of:
		"driftwood":  # On the floor, as long as the shed is deep.
			m.stuff = "wood"
			for i: int in [3, 6, 9, 11][high - 1]:
				var row := 0 if i < 4 else 1 if i < 7 else 2 if i < 9 else 3
				var along: int = i - [0, 4, 7, 9][row]
				var x := -0.84 + along * 0.185 + row * 0.092
				m.stick(Vector3(x, 0.20 + row * 0.155, -0.60), Vector3(x + 0.01 * (i % 3), 0.20 + row * 0.155, 0.44 + 0.05 * (i * 5 % 3)), 0.084, m.vary(WOOD, 0.08), 8)
		"stone":
			m.stuff = "stone"
			for i: int in [3, 5, 8, 11][high - 1]:
				var row := 0 if i < 5 else 1 if i < 9 else 2
				var a := i * 2.4
				m.ball(Vector3(0.55 + cos(a) * (0.30 - row * 0.12), 0.20 + row * 0.16, 0.02 + sin(a) * (0.36 - row * 0.13)), Vector3(0.155, 0.115, 0.14), m.vary(HomeKit.STONE, 0.06), 8, 6, 0.05)
		"planks":
			m.stuff = "boards"
			for i: int in [2, 4, 7, 9][high - 1]:
				m.box(Vector3(-0.52, 0.775 + i * 0.044, -0.38), Vector3(0.86, 0.036, 0.40), m.vary(PLANK, 0.05), Vector3(0, 0.022 * (i % 3 - 1), 0), 0.004)
		"bricks":
			m.stuff = "clay"
			for i: int in [5, 10, 15, 20][high - 1]:
				m.box(Vector3(0.19 + (i % 5) * 0.168 + 0.02 * (i / 5 % 2), 0.795 + (i / 5) * 0.094, -0.36), Vector3(0.155, 0.084, 0.27), m.vary(BRICK, 0.07), Vector3.ZERO, 0.006)
		"fibre":  # Sheaves on the top shelf.
			m.stuff = "straw"
			for i in high:
				var at := Vector3(-0.82 + i * 0.21, 1.355, -0.36)
				m.tube([at + Vector3(0, 0, -0.26), at + Vector3(0, 0.01, 0.0), at + Vector3(0, 0, 0.28)], [0.105, 0.070, 0.115], m.vary(Color("dfb95e"), 0.05), 9, 6)
				m.tube(range(9).map(func(k: int) -> Vector3: return at + Vector3(cos(k * TAU / 8.0) * 0.078, 0.01 + sin(k * TAU / 8.0) * 0.078, 0.0)), range(9).map(func(_k: int) -> float: return 0.016), HomeKit.CORAL, 5, 8)
		"clay":  # Crocks of it, with a cloth over.
			for i: int in [1, 2, 3, 3][high - 1]:
				var at := Vector3(0.25 + i * 0.29, 1.27, -0.38)
				m.stuff = "thrown"
				HomeKit.turned(m, at, [[0.0, 0.0], [0.0, 0.085], [0.09, 0.125], [0.18, 0.115], [0.20, 0.10]], [Color("6fa58f"), Color("e6c49a"), Color("5f8fa8")][i], 14)
				m.stuff = "smooth"
				m.ball(at + Vector3(0, 0.20, 0), Vector3(0.10, 0.055, 0.10), Color("d9805c"), 10, 5)
	m.stuff = ""


static func _on_the_saw(m: MeshKit, size: int, done: bool) -> void:
	if not done:
		m.stuff = "wood"
		m.stick(Vector3(-0.86, 0.68, 0), Vector3(0.86, 0.68, 0), 0.105, WOOD, 11)
		for i in size:  # The rest wait under it.
			m.stick(Vector3(-0.78, 0.10, -0.18 + 0.17 * (i % 3)) + Vector3(0, 0.15 * (i / 3), 0), Vector3(0.78, 0.10, -0.18 + 0.17 * (i % 3)) + Vector3(0, 0.15 * (i / 3), 0), 0.078, m.vary(WOOD, 0.07), 8)
	else:
		m.stuff = "boards"
		for i in size * 2:
			m.box(Vector3(0.02 * (i % 2), 0.605 + i * 0.042, 0), Vector3(1.60, 0.036, 0.30), m.vary(PLANK, 0.05), Vector3(0, 0.025 * (i % 3 - 1), 0), 0.004)
	m.stuff = "sand"
	m.ball(Vector3(0.0, 0.0, 0.10), Vector3(0.26, 0.055, 0.22), Color("e8c98f"), 12, 4, 0.05)  # Sawdust.
	m.stuff = ""


static func _at_the_kiln(m: MeshKit, size: int, done: bool) -> void:
	if done:
		m.stuff = "clay"
		for i in size * 2 + 1:
			m.box(Vector3(-0.20 + (i % 3) * 0.20 + 0.04 * (i / 3 % 2), 0.045 + (i / 3) * 0.088, 0.66), Vector3(0.185, 0.080, 0.115), m.vary(BRICK, 0.07), Vector3.ZERO, 0.006)
		m.stuff = ""
		return
	m.glow = 1.0
	m.ball(MOUTH + Vector3(0, -0.03, 0.055), Vector3(0.145, 0.120, 0.03), Color("ff9a3c"), 14, 6)
	m.ball(MOUTH + Vector3(0.01, -0.06, 0.075), Vector3(0.085, 0.070, 0.02), Color("ffe08a"), 10, 5)
	m.glow = 0.0


# --- The storehouse ---------------------------------------------------------------------------------------------------


## An open shed of old boat boards on four stones, two shelves deep.
static func _storehouse(m: MeshKit) -> void:
	m.part(1, "set")
	for x: float in [-0.94, 0.94]:
		for z: float in [-0.72, 0.76]:
			m.stuff = "stone"
			m.ball(Vector3(x * 0.945, 0.02, z), Vector3(0.112, 0.11, 0.15), m.vary(HomeKit.STONE, 0.04), 10, 6, 0.05)
	m.part(2, "post")
	m.stuff = "wood"
	for x: float in [-0.94, 0.94]:
		m.stick(Vector3(x, 0, 0.76), Vector3(x, 1.94, 0.76), 0.058, DARK, 9)
		m.stick(Vector3(x, 0, -0.72), Vector3(x, 1.56, -0.72), 0.058, DARK, 9)
	m.part(3, "lay")
	HomeKit.boards(m, Vector3(0, 0.085, 0), Vector2(1.92, 1.56), 7, 0.05, WOOD)
	m.part(4, "lay")
	var old := [Color("8fb0a8"), Color("9dbab0"), Color("86a69f"), Color("a7b9a4"), Color("d8d2bd")]  # Boards off more than one boat.
	for i in 6:
		var y := 0.235 + i * 0.225
		m.box(Vector3(0, y, -0.76), Vector3(1.90, 0.205, 0.04), m.vary(old[i * 3 % 5], 0.03), Vector3.ZERO, 0.008)
		for x: float in [-0.965, 0.965]:
			m.box(Vector3(x, y, 0.02), Vector3(0.04, 0.205, 1.42), m.vary(old[(i * 2 + int(x > 0.0)) % 5], 0.03), Vector3.ZERO, 0.008)
	m.part(5, "lay")
	for y: float in [0.73, 1.225]:
		m.box(Vector3(0, y, -0.40), Vector3(1.88, 0.05, 0.62), WOOD.lightened(0.08), Vector3.ZERO, 0.005)
		m.box(Vector3(0, y - 0.005, -0.085), Vector3(1.88, 0.07, 0.03), DARK, Vector3.ZERO, 0.004)
	m.stick(Vector3(0.05, 0.1, -0.12), Vector3(0.05, 1.68, -0.12), 0.034, DARK, 8)
	m.part(6, "lay")
	m.stick(Vector3(-1.0, 1.93, 0.78), Vector3(1.0, 1.93, 0.78), 0.052, DARK, 9)
	m.stick(Vector3(-1.0, 1.56, -0.74), Vector3(1.0, 1.56, -0.74), 0.045, DARK, 8)
	for x: float in [-0.94, 0.94]:
		m.stick(Vector3(x, 1.95, 0.92), Vector3(x, 1.52, -0.86), 0.040, DARK, 8)
	m.part(7, "hang")
	m.stuff = "shingle"
	for row in 6:
		var t := row / 5.0
		for i in 8:
			var x := -0.875 + i * 0.248 + 0.014 * (row % 2)
			m.box(Vector3(x, lerpf(1.615, 2.0, t), lerpf(-0.79, 0.79, t)), Vector3(0.240, 0.040, 0.42), m.vary(ROOF, 0.05), Vector3(-0.235 + 0.02 * ((i + row) % 2), 0, 0), 0.008)
	m.part(8, "hang")
	m.stuff = "iron"
	m.tube([Vector3(0.94, 1.66, 0.82), Vector3(0.94, 1.63, 0.90), Vector3(0.94, 1.56, 0.90), Vector3(0.94, 1.545, 0.85)], [0.012, 0.012, 0.012, 0.010], HomeKit.IRON, 6, 6)
	m.stuff = "rope"
	for j in 3:
		m.tube(range(17).map(func(k: int) -> Vector3: return Vector3(0.94 + 0.02 * j - 0.02, 1.44 - 0.012 * j + cos(k * TAU / 16.0) * 0.12, 0.875 + 0.018 * j + sin(k * TAU / 16.0) * 0.03)), range(17).map(func(_k: int) -> float: return 0.014), HomeKit.ROPE, 5, 16)
	m.stuff = ""


# --- The saw ----------------------------------------------------------------------------------------------------------


## Two trestles, and between them a frame from which the saw hangs like the weight of a clock. Every step of the crab swings it.
static func _saw_bench(m: MeshKit) -> void:
	m.stuff = "wood"
	m.part(1, "post")
	for x: float in [-0.62, 0.62]:
		for z: float in [-1.0, 1.0]:
			m.stick(Vector3(x, 0, z * 0.36), Vector3(x, 0.60, -z * 0.10), 0.036, WOOD, 8)
		m.box(Vector3(x, 0.575, 0), Vector3(0.10, 0.05, 0.34), WOOD.lightened(0.1), Vector3.ZERO, 0.005)
	m.stick(Vector3(-0.62, 0.24, 0), Vector3(0.62, 0.24, 0), 0.028, WOOD.darkened(0.08), 7)
	m.part(2, "post")
	for x: float in [-0.30, 0.30]:
		for z: float in [-1.0, 1.0]:
			m.stick(Vector3(x, 0, z * 0.42), Vector3(x, 1.76, z * 0.02), 0.040, DARK, 9)
		m.stick(Vector3(x, 0.98, -0.185), Vector3(x, 0.98, 0.185), 0.024, DARK, 7)
	m.part(3, "lay")
	m.stick(Vector3(-0.42, 1.72, 0), Vector3(0.42, 1.72, 0), 0.050, DARK.lightened(0.06), 10)
	m.part(4, "rope")
	for x: float in [-0.30, 0.30]:
		HomeKit.binding(m, Vector3(x, 1.72, 0), 0.066, 0.08, 3)
	m.stuff = ""


static func _saw_bench__saw(m: MeshKit) -> void:
	m.stuff = "wood"
	m.stick(Vector3(0, 1.72, 0), Vector3(0, 1.08, 0), 0.030, WOOD, 8)
	m.stuff = "smooth"
	m.tube([Vector3(0, 0.80, -0.50), Vector3(0, 0.98, -0.47), Vector3(0, 1.08, -0.25), Vector3(0, 1.10, 0), Vector3(0, 1.08, 0.25), Vector3(0, 0.98, 0.47), Vector3(0, 0.80, 0.50)], [0.026, 0.032, 0.034, 0.036, 0.034, 0.032, 0.026], HomeKit.CORAL, 9, 18)
	m.stuff = "iron"
	m.box(Vector3(0, 0.845, 0), Vector3(0.012, 0.075, 0.98), Color("b9c0c4"), Vector3.ZERO, 0.0)
	for i in 20:
		m.box(Vector3(0, 0.806, -0.456 + i * 0.048), Vector3(0.011, 0.030, 0.030), Color("dfe4e6"), Vector3(PI * 0.25, 0, 0), 0.0)
	m.stuff = "stone"
	for z: float in [-0.50, 0.50]:  # What makes it swing.
		m.ball(Vector3(0, 0.755, z), Vector3(0.075, 0.085, 0.060), HomeKit.STONE, 10, 7, 0.03)
	m.stuff = "rope"
	for z: float in [-0.50, 0.50]:
		m.tube(range(9).map(func(k: int) -> Vector3: return Vector3(cos(k * TAU / 8.0) * 0.078, 0.755, z + sin(k * TAU / 8.0) * 0.063)), range(9).map(func(_k: int) -> float: return 0.011), HomeKit.ROPE, 5, 8)
	m.stuff = ""


# --- The kiln ---------------------------------------------------------------------------------------------------------


## The shape of a bottle, thrown like one pot, with a glaze that ran down its shoulder.
static func _kiln(m: MeshKit) -> void:
	m.part(1, "set")
	m.stuff = "stone"
	for i in 11:
		var a := (i + 0.5) * TAU / 11.0
		m.ball(Vector3(cos(a) * 0.37, 0.055, sin(a) * 0.38), Vector3(0.130, 0.085, 0.115), m.vary(HomeKit.STONE, 0.06), 7, 4, 0.04)
	m.part(2, "shape")
	m.stuff = "thrown"
	var glaze := Color("e6c49a")
	m.surf(24, 20, func(u: float, v: float) -> Vector3:
		var at := bottle(v)
		return Vector3(cos(u * TAU) * at.x, at.y, sin(u * TAU) * at.x),
		func(u: float, v: float, p: Vector3) -> Color:
			var runs := 1.02 + 0.10 * sin(u * TAU * 5.0) + 0.05 * sin(u * TAU * 11.0 + 1.0)
			return glaze if p.y > runs else Color("cf7b52").lerp(Color("b9623f"), 0.35 * float(int(p.y * 14.0) % 2)) if v < 0.92 else Color("7a4433"), true)
	m.part(3, "set")
	m.stuff = "clay"
	for i in 9:  # Bricks round the mouth.
		var a := PI * (i + 0.5) / 9.0
		m.box(MOUTH + Vector3(cos(a) * 0.225, -0.02 + sin(a) * 0.235, 0.010), Vector3(0.105, 0.070, 0.10), m.vary(BRICK, 0.06), Vector3(0, 0, a), 0.006)
	for x: float in [-0.225, 0.225]:
		for i in 3:
			m.box(MOUTH + Vector3(x, -0.08 - 0.092 * i, 0.010), Vector3(0.105, 0.084, 0.10), m.vary(BRICK, 0.06), Vector3.ZERO, 0.006)
	m.stuff = "smooth"
	m.surf(10, 5, func(u: float, v: float) -> Vector3:  # The dark inside lies on the round of the wall, arched at the top.
		var x := (u - 0.5) * 0.40
		var y := lerpf(0.15, 0.40 + sqrt(maxf(0.0, 0.042 - x * x)), v)
		var out := remap(y, 0.06, 0.28, 0.455, 0.47) if y < 0.28 else remap(y, 0.28, 0.52, 0.47, 0.485)
		return Vector3(x, y, minf(sqrt(out * out - x * x) + 0.022, 0.504)),
		func(_u: float, _v: float, _p: Vector3) -> Color: return Color("3a1f18"), false, true)
	m.stuff = "stone"
	m.box(Vector3(0, 0.135, 0.42), Vector3(0.52, 0.045, 0.15), HomeKit.STONE, Vector3.ZERO, 0.008)
	m.stuff = ""


## Its outline: how far out (x) and how high (y), from the foot up and a little way back down inside.
static func bottle(v: float) -> Vector2:
	const LINE: Array[Vector2] = [Vector2(0.43, 0.06), Vector2(0.47, 0.28), Vector2(0.485, 0.52), Vector2(0.455, 0.78), Vector2(0.37, 1.04), Vector2(0.26, 1.28), Vector2(0.185, 1.50), Vector2(0.155, 1.70), Vector2(0.16, 1.80), Vector2(0.20, 1.86), Vector2(0.195, 1.90), Vector2(0.15, 1.89), Vector2(0.125, 1.80), Vector2(0.0, 1.74)]
	var k := v * (LINE.size() - 1)
	var i := mini(int(k), LINE.size() - 2)
	return LINE[i].cubic_interpolate(LINE[i + 1], LINE[maxi(0, i - 1)], LINE[mini(LINE.size() - 1, i + 2)], k - i)


# --- Of planks --------------------------------------------------------------------------------------------------------


## Four posts, a bench along each side and a roof that is mostly sky.
static func _pergola(m: MeshKit) -> void:
	var paint := Color("6fa58f")
	m.stuff = "boards"
	for x: float in [-1.30, 1.30]:
		m.part(1, "post")
		for z: float in [-0.80, 0.80]:
			m.box(Vector3(x, 0.96, z), Vector3(0.115, 1.92, 0.115), m.vary(PLANK, 0.04), Vector3.ZERO, 0.006)
			m.box(Vector3(x, 0.07, z), Vector3(0.175, 0.14, 0.175), paint, Vector3.ZERO, 0.006)
		m.part(2, "lay")
		m.box(Vector3(x, 1.965, 0), Vector3(0.10, 0.13, 1.99), m.vary(PLANK.darkened(0.06), 0.03), Vector3.ZERO, 0.006)
		m.part(3, "lay")
		var side := signf(x)
		for i in 3:
			m.box(Vector3(x - side * (0.12 + 0.135 * i), 0.435, 0), Vector3(0.125, 0.045, 1.44), m.vary(PLANK, 0.05), Vector3.ZERO, 0.005)
		for z: float in [-0.58, 0.58]:
			m.box(Vector3(x - side * 0.25, 0.205, z), Vector3(0.36, 0.41, 0.07), m.vary(PLANK.darkened(0.10), 0.03), Vector3.ZERO, 0.005)
		for i in 9:  # Slats behind it, with something painted in every third.
			m.box(Vector3(x, 0.745, -0.66 + i * 0.165), Vector3(0.035, 0.51, 0.085), paint if i % 3 == 1 else m.vary(PLANK, 0.05), Vector3.ZERO, 0.004)
		m.box(Vector3(x, 1.02, 0), Vector3(0.075, 0.055, 1.50), PLANK.darkened(0.08), Vector3.ZERO, 0.004)
	m.part(4, "lay")
	for i in 7:
		m.box(Vector3(0, 2.075, -0.90 + i * 0.30), Vector3(3.0 - 0.10 * (i % 2), 0.10, 0.065), m.vary(PLANK, 0.05), Vector3.ZERO, 0.006)
	m.part(5, "lay")
	for i in 8:
		m.box(Vector3(-1.16 + i * 0.332, 2.145, 0), Vector3(0.050, 0.040, 1.98), paint, Vector3.ZERO, 0.004)
	m.part(6, "hang")
	m.stuff = ""
	for i in 34:  # Whatever climbs, climbed.
		var t := i / 33.0
		var at := Vector3(lerpf(-1.36, 0.70, pow(t, 0.8)), 2.18 + 0.03 * sin(i * 2.1), 0.80 - 0.55 * t + 0.16 * sin(i * 1.7)) if i > 11 else Vector3(-1.36 + 0.03 * sin(i * 2.0), 0.18 + i * 0.17, 0.84 + 0.03 * cos(i * 2.0))
		m.ball(at, Vector3(0.105, 0.030, 0.085), m.vary(Color("6b9450"), 0.08), 7, 4, 0.05)
		if i % 5 == 3:
			m.daisy(at + Vector3(0, 0.045, 0.03), 0.075, Color("fbf6e6"), Color("f6d36b"), 6)


# --- Of bricks --------------------------------------------------------------------------------------------------------


static func _bricks(m: MeshKit, middle: Vector3, size: Vector3, rows: int, across: int) -> void:
	m.stuff = "plaster"
	m.box(middle, size - Vector3(0.02, 0.0, 0.02), MORTAR, Vector3.ZERO, 0.0)
	m.stuff = "clay"
	var high := size.y / rows
	for row in rows:
		var wide := size.x / across
		var y := middle.y - size.y * 0.5 + (row + 0.5) * high
		for i in across + row % 2:
			var from := maxf(-size.x * 0.5, -size.x * 0.5 + (i - 0.5 * (row % 2)) * wide)
			var to := minf(size.x * 0.5, -size.x * 0.5 + (i + 1 - 0.5 * (row % 2)) * wide)
			m.box(Vector3(middle.x + (from + to) * 0.5, y, middle.z), Vector3(to - from - 0.014, high - 0.014, size.z), m.vary(BRICK, 0.08), Vector3.ZERO, 0.004)


## Two piers and a round arch between them, with a line of glazed tiles and a lamp at the top of it.
static func _brick_arch(m: MeshKit) -> void:
	_arch(m, true)


static func _brick_arch_off(m: MeshKit) -> void:
	_arch(m, false)


static func _arch(m: MeshKit, lit: bool) -> void:
	var glaze := Color("3f8f98")
	for x: float in [-1.05, 1.05]:
		m.part(1, "set")
		_bricks(m, Vector3(x, 0.62, 0), Vector3(0.50, 1.24, 0.42), 9, 2)
		m.stuff = "stone"
		m.box(Vector3(x, 0.045, 0), Vector3(0.60, 0.09, 0.52), HomeKit.STONE, Vector3.ZERO, 0.008)
		m.part(2, "lay")
		m.box(Vector3(x, 1.265, 0), Vector3(0.58, 0.07, 0.50), HomeKit.STONE.lightened(0.08), Vector3.ZERO, 0.006)
	m.part(3, "set")
	const STONES := 15
	for i in STONES:
		var a := PI * (i + 0.5) / STONES
		var out := Vector3(cos(a), sin(a), 0)
		m.stuff = "clay"
		m.box(Vector3(0, 1.28, 0) + out * 0.965 * Vector3(1.0, 0.90, 1.0), Vector3(0.27, 0.172, 0.40), m.vary(BRICK, 0.08), Vector3(0, 0, a), 0.005)
		m.stuff = "smooth"
		m.box(Vector3(0, 1.28, 0) + out * 1.13 * Vector3(1.0, 0.885, 1.0), Vector3(0.055, 0.226, 0.44), glaze if i % 2 == 0 else Color("f3e9d4"), Vector3(0, 0, a), 0.004)
	m.part(4, "hang")
	m.stuff = "iron"
	m.stick(Vector3(0, 2.04, 0), Vector3(0, 1.68, 0), 0.010, HomeKit.IRON, 6)
	HomeKit.turned(m, Vector3(0, 1.36, 0), [[0.0, 0.0], [0.0, 0.10], [0.03, 0.10]], HomeKit.IRON, 12)
	HomeKit.turned(m, Vector3(0, 1.36, 0), [[0.27, 0.125], [0.29, 0.12], [0.36, 0.03], [0.38, 0.0]], HomeKit.IRON, 12)
	m.stuff = "smooth"
	m.glow = 0.95 if lit else 0.0
	m.ball(Vector3(0, 1.51, 0), Vector3(0.095, 0.135, 0.095), Color("ffd98a") if lit else Color("cfd6cc"), 12, 8)
	m.glow = 0.0
	m.stuff = ""


## A square basin of brick with glazed tiles inside, wide enough along the rim to sit on.
static func _tiled_pool(m: MeshKit) -> void:
	var glaze := Color("3f8f98")
	for side in 4:
		m.xf = Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO)
		m.part(1, "set")
		_bricks(m, Vector3(-0.10, 0.19, 0.84), Vector3(1.68, 0.38, 0.20), 3, 4)  # Each side ends where the next begins.
		m.part(2, "lay")
		m.stuff = "smooth"
		for i in 4:
			m.box(Vector3(-0.76 + i * 0.415, 0.405, 0.83), Vector3(0.402, 0.050, 0.262), m.vary(glaze if i % 2 == 0 else Color("f3e9d4"), 0.03), Vector3.ZERO, 0.006)
		m.box(Vector3(0, 0.355, 0.728), Vector3(1.47, 0.05, 0.02), glaze.darkened(0.12), Vector3.ZERO, 0.0)  # And down to the water.
	m.xf = Transform3D.IDENTITY
	m.part(3, "shape")
	m.stuff = "smooth"
	m.surf(8, 8, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 1.46, 0.33 + 0.004 * sin(u * 9.0 + v * 5.0), (0.5 - v) * 1.46),
			func(u: float, v: float, _p: Vector3) -> Color: return Color("7fd0d2").lerp(Color("3fa2b4"), 0.75 * (1.0 - 1.6 * maxf(absf(u - 0.5), absf(v - 0.5)))), false, true)
	m.part(4, "hang")
	m.stuff = "leaf"
	for p: Array in [[Vector3(-0.40, 0.342, -0.34), 0.15], [Vector3(-0.55, 0.342, -0.05), 0.11], [Vector3(0.42, 0.342, 0.30), 0.12]]:
		m.ball(p[0], Vector3(p[1], 0.010, p[1]), m.vary(Color("5f9a58"), 0.05), 12, 4)
	m.stuff = ""
	m.daisy(Vector3(-0.38, 0.375, -0.32), 0.085, Color("f7c9d4"), Color("f6d36b"), 8)


## Laid in a zigzag, as the oldest streets are.
static func _brick_path(m: MeshKit) -> void:
	m.part(1, "set")
	m.stuff = "sand"
	m.box(Vector3(0, 0.014, 0), Vector3(1.0, 0.028, 1.0), Color("cdb592"), Vector3.ZERO, 0.0)
	m.stuff = "clay"
	for column in 4:
		m.part(2 + column, "lay")
		for i in 6:
			var turned := -1.0 if column % 2 else 1.0
			var at := Vector2(-0.375 + column * 0.25, -0.39 + i * 0.156)
			m.box(Vector3(at.x, 0.034, at.y), Vector3(0.255, 0.036, 0.105), m.vary(BRICK, 0.09), Vector3(0, turned * 0.62, 0), 0.004)
	m.stuff = ""
