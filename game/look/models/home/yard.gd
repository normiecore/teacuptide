extends RefCounted
## The storehouse, the machines and what is made of planks and bricks. The rules are in core/refine.gd. See FurnitureModels
## for what these constants mean.

const HEIGHT := {"storehouse": 2.12, "loose_pile": 0.14, "saw_bench": 1.84, "kiln": 1.90, "pergola": 2.28, "brick_arch": 2.26, "brick_arch_off": 2.26, "tiled_pool": 0.46, "brick_path": 0.055,
	"rope_walk": 2.03, "water_wheel": 2.31, "awning": 2.30, "net_bed": 1.0, "hanging_bridge": 1.36}
const RISES := {"storehouse": [0.0, 0.93, 2.32]}  ## How much taller each stage makes it.
const SEATS := {
	"pergola": [[Vector3(-0.85, 0.18, 0.0), PI * 0.5, "sit"], [Vector3(0.85, 0.18, 0.0), -PI * 0.5, "sit"]],
	"tiled_pool": [[Vector3(0, 0.17, 0.74), PI, "sit"], [Vector3(0, 0.17, -0.74), 0.0, "sit"]],
	"awning": [[Vector3(-0.42, 0.03, 0.25), 0.0, "floor"], [Vector3(0.48, 0.03, 0.25), 0.0, "floor"]],
	"net_bed": [[Vector3(0.80, 0.62, -0.34), PI * 0.5, "lie"], [Vector3(0.80, 0.62, 0.34), PI * 0.5, "lie"]],
	"hanging_bridge": [[Vector3(0, 0.155, 0.19), 0.0, "sit"]],
}
const UNDER := {"storehouse": [1.10, 0.94, 0.80], "loose_pile": [0.50, 0.46, 0.70], "saw_bench": [0.96, 0.44, 0.62], "kiln": [0.62, 0.60, 0.85],
	"pergola": [[0.0, 0.0, 1.45, 0.95, 0.34], [-1.10, 0.0, 0.34, 0.72, 0.66], [1.10, 0.0, 0.34, 0.72, 0.66]],
	"brick_arch": [[-1.05, 0.0, 0.46, 0.42, 0.82], [1.05, 0.0, 0.46, 0.42, 0.82]], "tiled_pool": [1.06, 1.06, 0.80], "brick_path": [0.62, 0.62, 0.35],
	"rope_walk": [1.45, 0.50, 0.62], "water_wheel": [1.04, 1.04, 0.85], "awning": [1.35, 0.95, 0.36], "net_bed": [1.25, 0.80, 0.50], "hanging_bridge": [[-1.25, 0.0, 0.30, 0.45, 0.8], [1.25, 0.0, 0.30, 0.45, 0.8], [0.0, 0.0, 1.0, 0.36, 0.45]]}
const TOUCH := {
	"storehouse": [Vector3(-0.6, 0.5, 0.2), Vector3(0.6, 0.5, 0.2), Vector3(-0.6, 1.3, 0), Vector3(0.6, 1.3, 0), Vector3(0, 1.8, 0), Vector3(0, 0.9, 0)],
	"loose_pile": [Vector3(0, 0.25, 0), Vector3(-0.25, 0.2, 0.2), Vector3(0.25, 0.2, 0.2)],
	"saw_bench": [Vector3(-0.6, 0.5, 0), Vector3(0.6, 0.5, 0), Vector3(0, 0.9, 0), Vector3(0, 1.5, 0)],
	"kiln": [Vector3(0, 0.45, 0.2), Vector3(0, 0.9, 0), Vector3(0, 1.45, 0)],
	"pergola": [Vector3(-1.0, 0.5, 0), Vector3(1.0, 0.5, 0), Vector3(-1.1, 1.2, 0), Vector3(1.1, 1.2, 0)],
	"brick_arch": [Vector3(-1.05, 0.5, 0), Vector3(1.05, 0.5, 0), Vector3(-0.95, 1.3, 0), Vector3(0.95, 1.3, 0), Vector3(0, 1.75, 0)],
	"tiled_pool": [Vector3(0, 0.3, 0), Vector3(0, 0.3, 0.85), Vector3(0, 0.3, -0.85), Vector3(0.85, 0.3, 0), Vector3(-0.85, 0.3, 0)],
	"rope_walk": [Vector3(-1.2, 0.8, 0), Vector3(-0.5, 0.8, 0), Vector3(0.3, 0.8, 0), Vector3(1.1, 0.6, 0), Vector3(-0.7, 1.7, 0), Vector3(0.7, 1.7, 0)],
	"water_wheel": [Vector3(0, 0.25, 0.7), Vector3(0, 0.95, 0.2), Vector3(-0.55, 0.95, 0.2), Vector3(0.55, 0.95, 0.2), Vector3(0, 1.6, 0.2)],
	"awning": [Vector3(-0.7, 1.8, 0), Vector3(0.7, 1.8, 0), Vector3(0, 1.8, 0.4), Vector3(-0.4, 0.2, 0.3), Vector3(0.5, 0.2, 0.3)],
	"net_bed": [Vector3(-0.8, 0.5, 0), Vector3(0, 0.4, 0), Vector3(0.8, 0.5, 0)],
	"hanging_bridge": [Vector3(-1.2, 0.7, 0), Vector3(-0.5, 0.45, 0), Vector3(0.5, 0.45, 0), Vector3(1.2, 0.7, 0)]}
const PAINT := {"storehouse": ROOF, "loose_pile": WOOD, "saw_bench": HomeKit.CORAL, "kiln": Color("e6c49a"), "pergola": Color("6fa58f"), "brick_arch": Color("3f8f98"), "tiled_pool": Color("3f8f98"), "awning": HomeKit.CORAL, "net_bed": HomeKit.CORAL}
const MATTER := {"storehouse": "wood", "loose_pile": "wood", "saw_bench": "wood", "kiln": "stone", "pergola": "wood", "brick_arch": "stone", "tiled_pool": "stone", "brick_path": "stone",
	"rope_walk": "wood", "water_wheel": "wood", "awning": "cloth", "net_bed": "cloth", "hanging_bridge": "wood"}
const MOVES := {"saw_bench": {"saw": Vector3(0, 1.70, 0)}, "rope_walk": {"wheel": WHEEL}, "water_wheel": {"wheel": AXLE}}
const LAMPS := {"brick_arch": [Vector3(0, 1.50, 0.0), 0.85]}
const WATER := {"tiled_pool": 0.33}

const ROOF := Color("4f8f94")
const WOOD := Color("a98a66")
const DARK := Color("7f624c")
const PLANK := Color("d8b27a")
const BRICK := Color("c9714f")
const MORTAR := Color("e2cfb0")
const STRAW := Color("dcb765")
const WHEEL := Vector3(-1.40, 0.92, 0)  ## The middle of the rope walk's wheel, and of its hooks.
const AXLE := Vector3(0, 0.98, 0)  ## Of the water wheel.
const MAST := Vector3(-0.84, 2.08, -0.84)  ## Where the buckets start from, for other terraces,
const LONG := Vector3(0.84, 2.08, -0.84)  ## and for pots.
const TURNS := Vector3(0.80, 1.52, 0.60)  ## Where the belt leaves for the saw.
const FULL := 4  ## How many heights each pile on the shelves has.
const STORES := ["storehouse", "loose_pile"]
const PILES := ["driftwood", "stone", "fibre", "planks", "bricks", "clay", "rope"]  ## What is seen on them, in the order state() has it.
const STEPS := [1, 12, 40, 100]  ## So much of it makes the first, second, third and fourth height.
const UPSTAIRS := ["driftwood", "stone", "fibre"]  ## What there is most of goes on up, once there is a floor for it.
const STEPS_UP := [[40, 70, 110], [140, 190, 260]]  ## The same for the loft and for the floor over it.
const FLOORS := [2.045, 3.065]  ## How high up those are.
const ON_SHELVES := {"driftwood": [Vector3(-0.72, 0.28, 0.30), Vector3(-0.38, 0.28, 0.30)], "stone": [Vector3(0.40, 0.28, 0.20), Vector3(0.70, 0.28, 0.20)], "fibre": [Vector3(-0.72, 1.36, -0.2), Vector3(-0.35, 1.36, -0.2)],
	"planks": [Vector3(-0.72, 0.86, -0.2), Vector3(-0.32, 0.86, -0.2)], "bricks": [Vector3(0.32, 0.90, -0.2), Vector3(0.70, 0.90, -0.2)], "clay": [Vector3(0.32, 1.37, -0.3), Vector3(0.72, 1.37, -0.3)], "rope": [Vector3(0.05, 0.25, 0.60)]}  ## Where each pile lies, for a finger.
const UP_THERE := {"driftwood": [Vector3(-0.72, 0.18, 0.40), Vector3(-0.35, 0.18, 0.40)], "stone": [Vector3(0.52, 0.18, 0.25)], "fibre": [Vector3(-0.62, 0.62, -0.2), Vector3(-0.2, 0.62, -0.2)]}  ## The same over each floor.
const ON_PILE := {"driftwood": [Vector3(-0.3, 0.25, -0.15), Vector3(0.25, 0.25, -0.15)], "stone": [Vector3(0.24, 0.20, 0.30)], "fibre": [Vector3(-0.25, 0.20, 0.30)], "clay": [Vector3(-0.02, 0.15, 0.40)]}
## The rest of what can be brought home, each with a place of its own, so that whatever is in there can be seen and touched.
## In baskets under the beam in front,
const HANGS := ["shells", "glass", "copper", "reeds", "wax", "bark", "salt"]
const BASKET := Vector3(-0.78, 1.62, 0.72)  ## where the first of those has its bottom,
const APART := 0.26  ## and how far it is to the next.
## and on the floor along the front.
const STANDS := {"cloth": Vector3(-0.66, 0.11, 0.66), "copper_crab": Vector3(-0.36, 0.11, 0.67), "ship_window": Vector3(-0.16, 0.11, 0.67), "sandstone": Vector3(0.36, 0.11, 0.66), "ship_wheel": Vector3(0.70, 0.11, 0.66),
	"mussels": Vector3(-0.42, 0.0, 0.94), "seaweed": Vector3(-0.08, 0.0, 0.96), "pot_fish": Vector3(0.28, 0.0, 0.94)}  ## The last three drip, so they are on the ground before it.
const LYING := 0.27  ## How wide each of these is drawn,
const HANGING := 0.225  ## and what is in a basket.
## On the ground round the pile, from the front on. There the places are taken in turn.
const ROUND := [Vector2(-0.42, 0.56), Vector2(-0.21, 0.58), Vector2(0.0, 0.59), Vector2(0.21, 0.58), Vector2(0.42, 0.56), Vector2(-0.57, 0.34), Vector2(0.57, 0.34),
	Vector2(-0.58, 0.12), Vector2(0.58, 0.12), Vector2(-0.58, -0.10), Vector2(0.58, -0.10), Vector2(-0.57, -0.32), Vector2(0.57, -0.32), Vector2(-0.54, -0.52), Vector2(0.54, -0.52)]
const MOUTH := Vector3(0, 0.42, 0.435)  ## Of the kiln.
const TOP := Vector3(0, 1.94, 0)  ## Where its smoke comes out.

static var _shelves := {}


# --- What they have in them -------------------------------------------------------------------------------------------


static func state(thing: Dictionary, sim: Sim) -> String:
	if thing.id in STORES:
		return _heights(thing, sim) + "+".join([""] + others(thing, sim).map(func(each: Array) -> String: return each[0]))
	if Refine.is_machine(thing.id):
		var n := Refine.load_of(thing)
		return "" if n == 0 else "%d%s" % [ceili(n / 2.0), "done" if Refine.is_done(sim, thing, float(sim.state.get("last_seen_utc", 0.0))) else "on"]
	return ""


## How high each of the PILES is, and then those on every floor further up.
static func _heights(thing: Dictionary, sim: Sim) -> String:
	var own: Dictionary = sim.state.get("bag", {}).get("materials", {})
	var out := "".join(PILES.map(func(m: String) -> String: return str(height_of(int(own.get(m, 0))))))
	for floor_ in mini(Stages.built(thing) - 1, FLOORS.size()) if thing.id == "storehouse" else 0:
		out += "".join(UPSTAIRS.map(func(m: String) -> String: return str(height_of(int(own.get(m, 0)), STEPS_UP[floor_]))))
	return out


## Where a finger finds each pile that is there now, [[material, where]], in the thing's own space.
static func spots(thing: Dictionary, sim: Sim) -> Array:
	var now := _heights(thing, sim)
	var out := []
	for i in now.length():
		if now[i] != "0":
			var up := i - PILES.size()
			var of: String = PILES[i] if up < 0 else UPSTAIRS[up % UPSTAIRS.size()]
			var at: Array = (ON_SHELVES if thing.id == "storehouse" else ON_PILE).get(of, []) if up < 0 else UP_THERE[of].map(func(p: Vector3) -> Vector3: return p + Vector3(0, FLOORS[up / UPSTAIRS.size()], 0))
			for p: Vector3 in at:
				out.append([of, p])
	for each: Array in others(thing, sim):
		out.append([each[0], each[1] + Vector3(0, each[2] * 0.35, 0)])
	return out


## Where each of the others that there is some of lies: [[which, the middle of its foot, how wide]].
static func others(thing: Dictionary, sim: Sim) -> Array:
	var own: Dictionary = sim.state.get("bag", {}).get("materials", {})
	var some := func(of: String) -> bool: return int(own.get(of, 0)) > 0
	if thing.id == "loose_pile":
		var lie: Array = Materials.ALL.filter(func(of: String) -> bool: return not ON_PILE.has(of) and some.call(of))
		return range(mini(lie.size(), ROUND.size())).map(func(i: int) -> Array: return [lie[i], Vector3(ROUND[i].x, 0.0, ROUND[i].y), 0.20])
	if thing.id != "storehouse":
		return []
	var out := HANGS.filter(some).map(func(of: String) -> Array: return [of, BASKET + Vector3(APART * HANGS.find(of), 0.03, 0), HANGING])
	return out + STANDS.keys().filter(some).map(func(of: String) -> Array: return [of, STANDS[of], LYING])


## They are drawn as one, and only as fine as something so small is ever seen.
static func _others(thing: Dictionary, lie: Array) -> Mesh:
	var j := Join.new()
	j.least = 0.006
	var m := MeshKit.new(11)
	for each: Array in lie:
		var mesh: Mesh = pile(each[0]) if each[0] in Materials.MADE else PatchModels.gift(each[0])
		var box := mesh.get_aabb()
		var size: float = each[2] / maxf(box.size.x, maxf(box.size.z, box.size.y * 0.85))
		var middle := box.get_center()
		j.add(mesh, Transform3D(Basis.from_scale(Vector3.ONE * size), each[1] - Vector3(middle.x, box.position.y, middle.z) * size))
		if thing.id == "storehouse" and each[0] in HANGS:
			_basket(m, each[1] - Vector3(0, 0.03, 0))
	if not m.points.is_empty():
		j.add(m.mesh())
	return j.mesh()


static func _basket(m: MeshKit, at: Vector3) -> void:
	m.stuff = "straw"
	HomeKit.turned(m, at, [[0.0, 0.0], [0.0, 0.075], [0.035, 0.108], [0.072, 0.118], [0.082, 0.112], [0.072, 0.104], [0.028, 0.092], [0.024, 0.0]], m.vary(STRAW, 0.05), 12)
	m.stuff = "rope"
	for i in 3:
		var out := Vector3(sin(i * TAU / 3.0), 0, cos(i * TAU / 3.0)) * 0.112
		m.stick(at + out + Vector3(0, 0.074, 0), Vector3(at.x, 1.90, at.z + 0.05), 0.006, HomeKit.ROPE, 4)
	m.stuff = ""


static func height_of(count: int, steps := STEPS) -> int:
	return steps.filter(func(least: int) -> bool: return count >= least).size()


static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	var lie := others(thing, sim)
	if not lie.is_empty():
		var which := "%s %s" % [thing.id, lie.map(func(each: Array) -> String: return each[0])]
		if not _shelves.has(which):
			_shelves[which] = _others(thing, lie)
		look.put_mesh(_shelves[which], node, Vector3.ZERO, false).material_override = look.joined
	var now := _heights(thing, sim) if thing.id in STORES else state(thing, sim)
	if now == "" or now == "0".repeat(now.length()):
		return
	var key: String = thing.id + now
	if not _shelves.has(key):
		var m := MeshKit.new(9)
		match thing.id:
			"storehouse":
				for i in PILES.size():
					_pile(m, PILES[i], now[i].to_int())
				for i in range(PILES.size(), now.length()):
					var at := i - PILES.size()
					_pile_up(m, UPSTAIRS[at % UPSTAIRS.size()], now[i].to_int(), FLOORS[at / UPSTAIRS.size()])
			"loose_pile":
				for i in PILES.size():
					_heap(m, PILES[i], now[i].to_int())
			"saw_bench": _on_the_saw(m, now[0].to_int(), now.ends_with("done"))
			"rope_walk": _on_the_walk(m, now[0].to_int(), now.ends_with("done"))
			"kiln": _at_the_kiln(m, now[0].to_int(), now.ends_with("done"))
		_shelves[key] = m.mesh()
	look.put_mesh(_shelves[key], node, Vector3.ZERO, false)


## A little of what is made, for the satchel and for what flies into it. And wood tied in a bundle, for whoever carries it.
static func pile(of: String) -> Mesh:
	if not _shelves.has(of):
		var m := MeshKit.new(5)
		if of == "planks":
			m.stuff = "boards"
			for i in 5:
				m.box(Vector3(0.05 * (i % 2) - 0.02, 0.03 + (i / 2) * 0.062, -0.10 + 0.20 * (i % 2)) if i < 4 else Vector3(0.0, 0.158, 0.02), Vector3(0.78, 0.055, 0.185), m.vary(PLANK, 0.07), Vector3(0, 0.05 * (i % 3 - 1) if i < 4 else 0.24, 0), 0.006)
		elif of == "rope":
			for i in 5:
				coil(m, Vector3(0.0, 0.05 + i * 0.062, 0.0), 0.215 - 0.004 * (i % 2), i * 1.3)
			m.tube([Vector3(0.20, 0.33, 0.05), Vector3(0.31, 0.27, 0.13), Vector3(0.36, 0.10, 0.20), Vector3(0.40, 0.035, 0.32)], [0.034, 0.034, 0.034, 0.030], HomeKit.ROPE, 6, 9)
		elif of == "cloth":  # Folded, one on another, the top one turned back at a corner.
			m.stuff = "cloth"
			for i in 4:
				m.box(Vector3(0.012 * (i % 2), 0.05 + i * 0.088, 0.0), Vector3(0.62 - 0.02 * i, 0.078, 0.44), m.vary([HomeKit.CREAM, HomeKit.SEA, HomeKit.CREAM, HomeKit.CORAL][i], 0.02), Vector3(0, 0.05 * (i % 3 - 1), 0), 0.030)
				m.box(Vector3(0.012 * (i % 2), 0.05 + i * 0.088, 0.205), Vector3(0.60 - 0.02 * i, 0.014, 0.05), HomeKit.CREAM.darkened(0.08), Vector3(0, 0.05 * (i % 3 - 1), 0), 0.004)
		elif of == "driftwood":
			m.stuff = "wood"
			for i in 6:
				var at := Vector3(0, 0.075 + [0.0, 0.0, 0.0, 0.125, 0.125, 0.25][i], [-0.15, 0.0, 0.15, -0.075, 0.075, 0.0][i])
				var out := 0.40 + 0.03 * (i * 5 % 3)
				m.stick(at - Vector3(out, 0, 0), at + Vector3(0.80 - out, 0, 0), 0.074, m.vary(WOOD, 0.10), 7)
			m.stuff = "straw"
			for x: float in [-0.2, 0.2]:
				m.tube([Vector3(x, 0.0, -0.21), Vector3(x, 0.07, -0.235), Vector3(x, 0.40, -0.03), Vector3(x, 0.40, 0.03), Vector3(x, 0.07, 0.235), Vector3(x, 0.0, 0.21)], [0.022, 0.022, 0.022, 0.022, 0.022, 0.022], HomeKit.CORAL, 5, 10)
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
			for i in high:
				_sheaf(m, Vector3(-0.82 + i * 0.21, 1.355, -0.36))
		"rope":  # Coils on the floor, beside the wood.
			for i: int in [2, 4, 6, 8][high - 1]:
				coil(m, Vector3(0.05, 0.16 + i * 0.055, 0.58), 0.155, i * 1.9)
		"clay":  # Crocks of it, with a cloth over.
			for i: int in [1, 2, 3, 3][high - 1]:
				var at := Vector3(0.25 + i * 0.29, 1.27, -0.38)
				m.stuff = "thrown"
				HomeKit.turned(m, at, [[0.0, 0.0], [0.0, 0.085], [0.09, 0.125], [0.18, 0.115], [0.20, 0.10]], [Color("6fa58f"), Color("e6c49a"), Color("5f8fa8")][i], 14)
				m.stuff = "smooth"
				m.ball(at + Vector3(0, 0.20, 0), Vector3(0.10, 0.055, 0.10), Color("d9805c"), 10, 5)
	m.stuff = ""


static func _sheaf(m: MeshKit, at: Vector3) -> void:
	m.stuff = "straw"
	m.tube([at + Vector3(0, 0, -0.26), at + Vector3(0, 0.01, 0.0), at + Vector3(0, 0, 0.28)], [0.105, 0.070, 0.115], m.vary(Color("dfb95e"), 0.05), 9, 6)
	m.tube(range(9).map(func(k: int) -> Vector3: return at + Vector3(cos(k * TAU / 8.0) * 0.078, 0.01 + sin(k * TAU / 8.0) * 0.078, 0.0)), range(9).map(func(_k: int) -> float: return 0.016), HomeKit.CORAL, 5, 8)


## On a floor further up, behind the rail.
static func _pile_up(m: MeshKit, of: String, high: int, y: float) -> void:
	match of:
		"driftwood":
			m.stuff = "wood"
			for i: int in [3, 5, 7][high - 1] if high > 0 else 0:
				var row := int(i >= 4)
				m.stick(Vector3(-0.80 + (i - row * 4) * 0.165 + row * 0.082, y + 0.115 + row * 0.140, -0.55), Vector3(-0.79 + (i - row * 4) * 0.165 + row * 0.082, y + 0.115 + row * 0.140, 0.45), 0.076, m.vary(WOOD, 0.08), 7)
		"stone":
			m.stuff = "stone"
			for i: int in [3, 5, 7][high - 1] if high > 0 else 0:
				var a := i * 2.4
				var row := int(i >= 5)
				m.ball(Vector3(0.52 + cos(a) * (0.24 - row * 0.14), y + 0.12 + row * 0.14, 0.05 + sin(a) * (0.30 - row * 0.16)), Vector3(0.145, 0.105, 0.13), m.vary(HomeKit.STONE, 0.06), 8, 5, 0.05)
		"fibre":  # On the shelf.
			for i in high:
				_sheaf(m, Vector3(-0.62 + i * 0.24, y + 0.60, -0.38))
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
			var high := 0.605 + i * 0.042 if i < 8 else 0.285 + (i - 8) * 0.036  # What two blades cut lies under the rest, clear of them.
			m.box(Vector3(0.02 * (i % 2), high, 0), Vector3(1.60, 0.036 if i < 8 else 0.032, 0.30), m.vary(PLANK, 0.05), Vector3(0, 0.025 * (i % 3 - 1), 0), 0.004)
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


const OLD := [Color("8fb0a8"), Color("9dbab0"), Color("86a69f"), Color("a7b9a4"), Color("d8d2bd")]  ## Boards off more than one boat.


## It grows on its own ground: a loft with a ladder, then a third floor under a tall roof. What is on top has the roof.
static func _storehouse_up(m: MeshKit, n: int, of: int) -> void:
	match n:
		1: _shed(m, of == 1)
		2: _loft(m, of == 2)
		3: _high_roof(m)
	m.stuff = ""


static func _storehouse(m: MeshKit) -> void:
	_shed(m, true)


## An open shed of old boat boards on four stones, two shelves deep.
static func _shed(m: MeshKit, roof: bool) -> void:
	m.part(1, "set")
	for x: float in [-0.94, 0.94]:
		for z: float in [-0.72, 0.76]:
			m.stuff = "stone"
			m.ball(Vector3(x * 0.945, 0.02, z), Vector3(0.112, 0.11, 0.15), m.vary(HomeKit.STONE, 0.04), 10, 6, 0.05)
	m.part(2, "post")
	m.stuff = "wood"
	for x: float in [-0.94, 0.94]:
		m.stick(Vector3(x, 0, 0.76), Vector3(x, 1.94, 0.76), 0.058, DARK, 9)
		m.stick(Vector3(x, 0, -0.72), Vector3(x, 1.56 if roof else 1.94, -0.72), 0.058, DARK, 9)
	m.part(3, "lay")
	HomeKit.boards(m, Vector3(0, 0.085, 0), Vector2(1.92, 1.56), 7, 0.05, WOOD)
	m.part(4, "lay")
	_walls(m, 0.235, 6 if roof else 8)
	m.part(5, "lay")
	for y: float in [0.73, 1.225]:
		m.box(Vector3(0, y, -0.40), Vector3(1.88, 0.05, 0.62), WOOD.lightened(0.08), Vector3.ZERO, 0.005)
		m.box(Vector3(0, y - 0.005, -0.085), Vector3(1.88, 0.07, 0.03), DARK, Vector3.ZERO, 0.004)
	m.stick(Vector3(0.05, 0.1, -0.12), Vector3(0.05, 1.68, -0.12), 0.034, DARK, 8)
	m.part(6, "lay")
	m.stick(Vector3(-1.0, 1.93, 0.78), Vector3(1.0, 1.93, 0.78), 0.052, DARK, 9)
	if not roof:
		_skirt(m, 7, FLOORS[0])
		return
	m.stick(Vector3(-1.0, 1.56, -0.74), Vector3(1.0, 1.56, -0.74), 0.045, DARK, 8)
	for x: float in [-0.94, 0.94]:
		m.stick(Vector3(x, 1.95, 0.92), Vector3(x, 1.52, -0.86), 0.040, DARK, 8)
	m.part(7, "hang")
	_shingles(m, 1.615, 2.0)
	m.part(8, "hang")
	m.stuff = "iron"
	m.tube([Vector3(0.94, 1.66, 0.82), Vector3(0.94, 1.63, 0.90), Vector3(0.94, 1.56, 0.90), Vector3(0.94, 1.545, 0.85)], [0.012, 0.012, 0.012, 0.010], HomeKit.IRON, 6, 6)
	m.stuff = "rope"
	for j in 3:
		m.tube(range(17).map(func(k: int) -> Vector3: return Vector3(0.94 + 0.02 * j - 0.02, 1.44 - 0.012 * j + cos(k * TAU / 16.0) * 0.12, 0.875 + 0.018 * j + sin(k * TAU / 16.0) * 0.03)), range(17).map(func(_k: int) -> float: return 0.014), HomeKit.ROPE, 5, 16)
	m.stuff = ""


## Boards round the back and both sides, `rows` of them from `y` up.
static func _walls(m: MeshKit, y: float, rows: int) -> void:
	for i in rows:
		m.box(Vector3(0, y + i * 0.225, -0.76), Vector3(1.90, 0.205, 0.04), m.vary(OLD[i * 3 % 5], 0.03), Vector3.ZERO, 0.008)
		for x: float in [-0.965, 0.965]:
			m.box(Vector3(x, y + i * 0.225, 0.02), Vector3(0.04, 0.205, 1.42), m.vary(OLD[(i * 2 + int(x > 0.0)) % 5], 0.03), Vector3.ZERO, 0.008)


## A roof that is low at the back and high in front.
static func _shingles(m: MeshKit, back: float, front: float) -> void:
	m.stuff = "shingle"
	for row in 6:
		var t := row / 5.0
		for i in 8:
			var x := -0.875 + i * 0.248 + 0.014 * (row % 2)
			m.box(Vector3(x, lerpf(back, front, t), lerpf(-0.79, 0.79, t)), Vector3(0.240, 0.040, 0.42), m.vary(ROOF, 0.05), Vector3(-atan2(front - back, 1.58) + 0.02 * ((i + row) % 2), 0, 0), 0.008)


## What is left of the roof in front once there is a floor over it: one row that keeps the rain off.
static func _skirt(m: MeshKit, order: int, y: float) -> void:
	m.part(order, "hang")
	m.stuff = "shingle"
	for i in 8:
		m.box(Vector3(-0.875 + i * 0.248, y - 0.075, 0.90), Vector3(0.240, 0.040, 0.32), m.vary(ROOF, 0.05), Vector3(0.42 + 0.02 * (i % 2), 0, 0), 0.008)


## A floor with posts, walls, a shelf and a rail. `back` and `front` are how high its posts are.
static func _storey(m: MeshKit, y: float, back: float, front: float) -> void:
	m.stuff = "wood"
	m.part(1, "lay")
	HomeKit.boards(m, Vector3(0, y, 0), Vector2(1.96, 1.60), 7, 0.06, WOOD)
	m.part(2, "post")
	for x: float in [-0.93, 0.93]:
		m.stick(Vector3(x, y, 0.75), Vector3(x, y + front, 0.75), 0.050, DARK, 9)
		m.stick(Vector3(x, y, -0.72), Vector3(x, y + back, -0.72), 0.050, DARK, 9)
	m.part(3, "lay")
	_walls(m, y + 0.135, roundi((back - 0.05) / 0.225))
	m.part(4, "lay")
	m.box(Vector3(0, y + 0.465, -0.42), Vector3(1.86, 0.05, 0.58), WOOD.lightened(0.08), Vector3.ZERO, 0.005)
	m.stick(Vector3(-0.93, y + 0.27, 0.76), Vector3(0.93, y + 0.27, 0.76), 0.028, DARK, 7)
	m.part(5, "lay")
	m.stick(Vector3(-1.0, y + front, 0.77), Vector3(1.0, y + front, 0.77), 0.046, DARK, 8)


static func _loft(m: MeshKit, roof: bool) -> void:
	var y: float = FLOORS[0]
	_storey(m, y, 0.72 if roof else 0.96, 0.94)
	if roof:
		m.part(6, "hang")
		_shingles(m, y + 0.70, y + 0.985)
	else:
		_skirt(m, 6, FLOORS[1])
	m.part(7, "set")
	m.stuff = "wood"
	var foot := 0.98
	for x: float in [0.60, 0.86]:  # The ladder leans on the edge of the floor.
		m.stick(Vector3(x, 0, foot), Vector3(x, y + 0.36, 0.835), 0.026, DARK, 7)
	for i in 9:
		var up := 0.24 + i * 0.24
		m.stick(Vector3(0.60, up, lerpf(foot, 0.835, up / (y + 0.36))), Vector3(0.86, up, lerpf(foot, 0.835, up / (y + 0.36))), 0.019, WOOD, 6)


## The top floor. Its roof is steep, and a beam sticks out in front with a rope over a wheel.
static func _high_roof(m: MeshKit) -> void:
	var y: float = FLOORS[1]
	_storey(m, y, 0.72, 1.30)
	m.part(6, "hang")
	_shingles(m, y + 0.72, y + 1.35)
	m.part(7, "lay")
	m.stuff = "wood"
	m.stick(Vector3(-0.52, y + 1.19, 0.35), Vector3(-0.52, y + 1.19, 1.12), 0.042, DARK, 8)
	m.stick(Vector3(-0.93, y + 1.19, 0.35), Vector3(0.93, y + 1.19, 0.35), 0.036, DARK, 7)
	m.part(8, "rope")
	var over := Vector3(-0.52, y + 1.06, 1.04)
	m.xf = Transform3D(Basis(Vector3.UP, PI * 0.5), over)
	_pulley(m, Vector3.ZERO, 0.085, HomeKit.CORAL)
	m.xf = Transform3D.IDENTITY
	m.stuff = "rope"
	m.stick(over + Vector3(0, 0, 0.075), Vector3(-0.52, 2.42, 1.115), 0.014, HomeKit.ROPE, 5)
	m.stick(over - Vector3(0, 0, 0.075), Vector3(-0.52, y + 0.29, 0.79), 0.014, HomeKit.ROPE, 5)
	m.stuff = "iron"
	m.tube([Vector3(-0.52, 2.43, 1.115), Vector3(-0.52, 2.36, 1.115), Vector3(-0.52, 2.30, 1.145), Vector3(-0.52, 2.27, 1.115), Vector3(-0.52, 2.30, 1.085)], [0.013, 0.013, 0.013, 0.013, 0.008], HomeKit.IRON, 5, 8)


# --- The pile, until there is a storehouse ------------------------------------------------------------------------------


## Three old boards on the grass, so that nothing lies in the wet, and a bit of sail to throw over it.
static func _loose_pile(m: MeshKit) -> void:
	m.stuff = "wood"
	for z: float in [-0.26, 0.24]:
		m.stick(Vector3(-0.44, 0.03, z), Vector3(0.44, 0.03, z), 0.034, DARK, 7)
	var old := [Color("8fb0a8"), Color("d8d2bd"), Color("a7b9a4"), Color("9dbab0")]
	for i in 4:
		m.box(Vector3(-0.33 + i * 0.22, 0.078, 0.01 * (i % 2)), Vector3(0.20, 0.032, 0.84), m.vary(old[i], 0.03), Vector3(0, 0.02 * (i % 3 - 1), 0), 0.005)
	m.stuff = ""


static func _heap(m: MeshKit, of: String, high: int) -> void:
	if high == 0:
		return
	match of:
		"driftwood":  # Stacked along the back.
			m.stuff = "wood"
			for i: int in [3, 6, 9, 10][high - 1]:
				var row := 0 if i < 4 else 1 if i < 7 else 2 if i < 9 else 3
				var along: int = i - [0, 4, 7, 9][row]
				var z := -0.38 + along * 0.148 + row * 0.074
				m.stick(Vector3(-0.47 + 0.03 * (i % 3), 0.165 + row * 0.128, z), Vector3(0.44 + 0.03 * (i * 2 % 3), 0.165 + row * 0.128, z), 0.071, m.vary(WOOD, 0.09), 8)
		"stone":
			m.stuff = "stone"
			for i: int in [2, 4, 6, 7][high - 1]:
				var row := 0 if i < 4 else 1 if i < 6 else 2
				m.ball(Vector3([0.10, 0.31, 0.21, 0.38, 0.17, 0.30, 0.23][i], 0.150 + row * 0.10, [0.24, 0.23, 0.38, 0.38, 0.29, 0.31, 0.29][i]), Vector3(0.122, 0.092, 0.108), m.vary(HomeKit.STONE, 0.06), 8, 6, 0.05)
		"fibre":  # Sheaves on their side.
			m.stuff = "straw"
			for i: int in [1, 2, 3, 3][high - 1]:
				var at := Vector3(-0.32 + 0.15 * (i % 2) + 0.075 * (i / 2), 0.165 + 0.12 * (i / 2), 0.30)
				m.tube([at + Vector3(0, 0, -0.14), at + Vector3(0, 0.01, 0.0), at + Vector3(0, 0, 0.17)], [0.092, 0.060, 0.102], m.vary(Color("dfb95e"), 0.05), 9, 6)
				m.tube(range(9).map(func(k: int) -> Vector3: return at + Vector3(cos(k * TAU / 8.0) * 0.058, 0.01 + sin(k * TAU / 8.0) * 0.058, 0.0)), range(9).map(func(_k: int) -> float: return 0.013), HomeKit.CORAL, 5, 8)
		"clay":
			m.stuff = "clay"
			m.ball(Vector3(-0.02, 0.14, 0.40), Vector3(0.085, 0.062, 0.07), Color("c98a68"), 9, 6, 0.04)
	m.stuff = ""


const TWIN := 0.15  ## Metres from the middle that each blade hangs, once there are two.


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


## With its second blade: braces that keep the frame from swinging along, and iron where both of them hang.
static func _saw_bench_up(m: MeshKit, n: int, _of: int) -> void:
	if n == 1:
		_saw_bench(m)
		return
	m.stuff = "wood"
	for i in 4:
		var x := 1.0 if i % 2 else -1.0
		var z := 1.0 if i > 1 else -1.0
		m.part(i + 1, "post")
		m.stick(Vector3(x * 0.50, 0, z * 0.46), Vector3(x * 0.315, 1.20, z * 0.155), 0.026, WOOD.lightened(0.06), 7)
	m.stuff = "iron"
	for x: float in [-TWIN, TWIN]:
		m.part(5 if x < 0.0 else 6, "lay")
		m.box(Vector3(x, 1.72, 0), Vector3(0.085, 0.13, 0.13), Color("8f979c"), Vector3.ZERO, 0.010)
	m.stuff = ""


static func _saw_bench_up__saw(m: MeshKit, n: int) -> void:
	if n < 2:
		_saw_bench__saw(m)
		return
	for x: float in [-TWIN, TWIN]:
		_blade(m, x)


static func _saw_bench__saw(m: MeshKit) -> void:
	_blade(m, 0.0)


static func _blade(m: MeshKit, side: float) -> void:
	m.stuff = "wood"
	m.stick(Vector3(side, 1.72, 0), Vector3(side, 1.08, 0), 0.030, WOOD, 8)
	m.stuff = "smooth"
	m.tube([Vector3(side, 0.80, -0.50), Vector3(side, 0.98, -0.47), Vector3(side, 1.08, -0.25), Vector3(side, 1.10, 0), Vector3(side, 1.08, 0.25), Vector3(side, 0.98, 0.47), Vector3(side, 0.80, 0.50)], [0.026, 0.032, 0.034, 0.036, 0.034, 0.032, 0.026], HomeKit.CORAL, 9, 18)
	m.stuff = "iron"
	m.box(Vector3(side, 0.845, 0), Vector3(0.012, 0.075, 0.98), Color("b9c0c4"), Vector3.ZERO, 0.0)
	for i in 20:
		m.box(Vector3(side, 0.806, -0.456 + i * 0.048), Vector3(0.011, 0.030, 0.030), Color("dfe4e6"), Vector3(PI * 0.25, 0, 0), 0.0)
	m.stuff = "stone"
	for z: float in [-0.50, 0.50]:  # What makes it swing.
		m.ball(Vector3(side, 0.755, z), Vector3(0.075, 0.085, 0.060), HomeKit.STONE, 10, 7, 0.03)
	m.stuff = "rope"
	for z: float in [-0.50, 0.50]:
		m.tube(range(9).map(func(k: int) -> Vector3: return Vector3(side + cos(k * TAU / 8.0) * 0.078, 0.755, z + sin(k * TAU / 8.0) * 0.063)), range(9).map(func(_k: int) -> float: return 0.011), HomeKit.ROPE, 5, 8)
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


# --- The rope walk ----------------------------------------------------------------------------------------------------


## One turn of rope lying flat, with its strands to be seen.
static func coil(m: MeshKit, at: Vector3, radius: float, from: float, thick := 0.034) -> void:
	var was := m.stuff
	m.stuff = "rope"
	m.tube(range(21).map(func(k: int) -> Vector3: return at + Vector3(cos(from + k * TAU / 20.0) * radius, 0.0, sin(from + k * TAU / 20.0) * radius)),
			range(21).map(func(_k: int) -> float: return thick), m.vary(HomeKit.ROPE, 0.05), 6, 20)
	m.stuff = was


## The wheel of a ship, facing +z where it stands at `where`.
static func ship_wheel(m: MeshKit, where: Transform3D, radius: float) -> void:
	var ring := func(r: float, thick: float, color: Color) -> void:
		m.tube(range(25).map(func(k: int) -> Vector3: return where * Vector3(cos(k * TAU / 24.0) * r, sin(k * TAU / 24.0) * r, 0)), range(25).map(func(_k: int) -> float: return thick), color, 5, 24)
	m.stuff = "wood"
	ring.call(radius, radius * 0.095, DARK.lightened(0.05))
	for i in 8:
		var way := Vector3(cos(i * TAU / 8.0), sin(i * TAU / 8.0), 0)
		m.stick(where * (way * radius * 0.12), where * (way * radius * 1.10), radius * 0.048, WOOD, 4)
		m.tube([where * (way * radius * 1.06), where * (way * radius * 1.18), where * (way * radius * 1.32), where * (way * radius * 1.37)], [radius * 0.05, radius * 0.082, radius * 0.070, radius * 0.02], HomeKit.CORAL, 5, 3)  # The handles.
	m.stuff = "smooth"
	m.ball(where.origin, Vector3.ONE * radius * 0.19, HomeKit.BRASS, 8, 5)
	m.stuff = ""


static func _rope_walk_up(m: MeshKit, n: int, _of: int) -> void:
	match n:
		1: _walk_hooks(m)
		2: _walk_roof(m)
		3: _walk_screen(m)
		4: _walk_wheel(m)


## A frame with three hooks at one end, a sledge with a stone on it at the other, and two rests for the strands between.
static func _walk_hooks(m: MeshKit) -> void:
	m.stuff = "wood"
	m.part(1, "post")
	for z: float in [-0.30, 0.30]:
		m.stick(Vector3(-1.22, 0, z), Vector3(-1.22, 1.22, z * 0.86), 0.052, DARK, 6)
		m.stick(Vector3(-0.86, 0, z), Vector3(-1.20, 0.72, z * 0.92), 0.034, WOOD, 5)
	m.part(2, "lay")
	HomeKit.plank(m, Vector3(-1.22, 0.92, -0.38), Vector3(-1.22, 0.92, 0.38), 0.30, 0.06, WOOD.lightened(0.08), Vector3.RIGHT)
	m.stick(Vector3(-1.22, 1.20, -0.36), Vector3(-1.22, 1.20, 0.36), 0.040, DARK, 5)
	m.stuff = "iron"
	m.part(3, "hang")
	for i in 3:
		var at := _hook(i)
		m.tube([at + Vector3(-0.12, 0, 0), at + Vector3(0.02, 0, 0), at + Vector3(0.07, -0.035, 0), at + Vector3(0.045, -0.075, 0), at + Vector3(0.0, -0.06, 0)], [0.016, 0.016, 0.015, 0.014, 0.009], HomeKit.IRON, 4, 6)
	m.stuff = "wood"
	m.part(4, "post")
	for x: float in [-0.42, 0.36]:
		m.stick(Vector3(x, 0, 0), Vector3(x, 0.78, 0), 0.034, WOOD.darkened(0.06), 6)
		m.box(Vector3(x, 0.03, 0), Vector3(0.13, 0.06, 0.46), WOOD.darkened(0.08), Vector3.ZERO, 0.006)
		m.box(Vector3(x, 0.79, 0), Vector3(0.07, 0.055, 0.50), WOOD.lightened(0.06), Vector3.ZERO, 0.005)
		for i in 4:
			m.stick(Vector3(x, 0.80, -0.21 + i * 0.14), Vector3(x, 0.93, -0.21 + i * 0.14), 0.014, DARK, 4)
	m.part(5, "set")
	for z: float in [-0.22, 0.22]:
		m.tube([Vector3(0.80, 0.13, z), Vector3(0.88, 0.045, z), Vector3(1.10, 0.035, z), Vector3(1.40, 0.035, z)], [0.030, 0.038, 0.040, 0.036], DARK, 5, 5)
	for i in 4:
		m.box(Vector3(0.94 + i * 0.125, 0.095, 0), Vector3(0.115, 0.035, 0.52), m.vary(WOOD, 0.05), Vector3.ZERO, 0.005)
	m.stick(Vector3(1.10, 0.10, 0), Vector3(1.10, 0.96, 0), 0.044, DARK, 6)
	m.stick(Vector3(1.34, 0.11, 0), Vector3(1.11, 0.66, 0), 0.028, WOOD, 5)
	m.stuff = "iron"
	m.tube([Vector3(1.14, 0.88, 0), Vector3(1.00, 0.88, 0), Vector3(0.955, 0.845, 0), Vector3(0.985, 0.81, 0), Vector3(1.02, 0.825, 0)], [0.016, 0.016, 0.015, 0.014, 0.009], HomeKit.IRON, 4, 6)
	m.stuff = "stone"
	m.ball(Vector3(1.26, 0.19, 0.14), Vector3(0.13, 0.095, 0.11), HomeKit.STONE, 8, 5, 0.05)
	m.ball(Vector3(1.24, 0.18, -0.15), Vector3(0.11, 0.085, 0.10), HomeKit.DARK_STONE, 8, 5, 0.05)
	m.stuff = ""


static func _hook(i: int) -> Vector3:
	return Vector3(-1.10, 0.92 + (0.10 if i == 1 else -0.04), -0.17 + i * 0.17)


## Four posts and a roof of long grass, thick at the eaves and tied along its ridge.
static func _walk_roof(m: MeshKit) -> void:
	m.part(1, "post")
	m.stuff = "wood"
	for x: float in [-1.02, 1.32]:
		for z: float in [-0.36, 0.36]:
			m.stick(Vector3(x, 0, z), Vector3(x, 1.60, z), 0.044, DARK, 6)
	m.part(2, "lay")
	for z: float in [-0.36, 0.36]:
		m.stick(Vector3(-1.34, 1.60, z), Vector3(1.46, 1.60, z), 0.038, DARK, 5)
	for x: float in [-1.02, 1.32]:
		m.stick(Vector3(x, 1.60, -0.37), Vector3(x, 1.60, 0.37), 0.030, WOOD, 5)
		for s: float in [-1.0, 1.0]:
			m.stick(Vector3(x, 1.57, s * 0.37), Vector3(x, 1.86, 0), 0.028, WOOD, 5)
	m.stuff = "straw"
	for row in 3:  # Three courses a side, the lowest first.
		m.part(3 + row, "lay")
		for s: float in [-1.0, 1.0]:
			var low := Vector2(0.585 - row * 0.19, 1.51 + row * 0.131)
			var high := low + Vector2(-0.29, 0.200)
			m.surf(26, 3, func(u: float, v: float) -> Vector3:
				var at := roundi(v * 3.0)  # Down the inside, over the thick edge and up the outside.
				var ragged := 0.020 * sin(u * 71.0 + row * 2.0) + 0.012 * sin(u * 163.0 + s) if at in [1, 2] else 0.0
				var across := low + (low - high).normalized() * ragged if at in [1, 2] else high
				var thick: float = [0.0, 0.0, 0.085, 0.045][at]
				return Vector3(lerpf(-1.42, 1.50, u), across.y + thick, s * 0.76 * (across.x + thick * 0.4)),
				func(u: float, v: float, _p: Vector3) -> Color: return STRAW.darkened(0.34) if v < 0.5 else STRAW.lerp(Color("b98d45"), 0.5 * absf(sin(u * 97.0 + row)) + 0.18 * absf(sin(u * 31.0))), false, s < 0.0)
	m.part(6, "rope")
	m.tube([Vector3(-1.46, 1.910, 0), Vector3(-0.5, 1.925, 0), Vector3(0.6, 1.915, 0), Vector3(1.49, 1.910, 0)], [0.080, 0.088, 0.084, 0.080], STRAW.darkened(0.10), 7, 6)
	m.stuff = "rope"
	for i in 5:
		m.tube(range(7).map(func(k: int) -> Vector3: return Vector3(-1.22 + i * 0.63, 1.915 + cos(k * TAU / 6.0) * 0.100, sin(k * TAU / 6.0) * 0.100)), range(7).map(func(_k: int) -> float: return 0.020), HomeKit.CORAL, 4, 8)
	m.stuff = ""


## Reeds bound side by side along the back, and pegs over them with finished coils.
static func _walk_screen(m: MeshKit) -> void:
	m.stuff = "straw"
	for half in 2:
		m.part(1 + half, "lay")
		for front: bool in [true, false]:
			m.surf(48, 1, func(u: float, v: float) -> Vector3:
				var i := roundi(u * 48.0)
				var reed := i / 4 + half * 12
				var out := (0.034 if i % 2 else 0.0) * (1.0 if front else -1.0)
				return Vector3(-0.98 + half * 1.15 + u * 1.15, lerpf(0.04, 1.16 + 0.045 * sin(reed * 2.3), v), -0.455 + out),
				func(u: float, v: float, _p: Vector3) -> Color:
					return [Color("b9a35a"), Color("a3984f"), Color("c9b56d")][(roundi(u * 48.0) / 2) * 7 % 3].lerp(Color("8d8344"), 0.35 * (1.0 - v)), false, front)
	m.part(3, "rope")
	m.stuff = "rope"
	for y: float in [0.28, 0.98]:
		m.stick(Vector3(-1.00, y, -0.418), Vector3(1.33, y, -0.418), 0.020, HomeKit.ROPE, 4)
	m.part(4, "lay")
	m.stuff = "wood"
	m.stick(Vector3(-1.02, 1.34, -0.43), Vector3(1.32, 1.34, -0.43), 0.030, WOOD, 6)
	for i in 4:
		m.part(5 + i, "hang")
		var x := -0.66 + i * 0.52
		m.stuff = "wood"
		m.stick(Vector3(x, 1.085, -0.43), Vector3(x, 1.115, -0.29), 0.016, DARK, 4)
		m.stuff = "rope"
		m.tube(range(11).map(func(k: int) -> Vector3: return Vector3(x + sin(k * TAU / 10.0) * 0.125, 0.96 + cos(k * TAU / 10.0) * 0.150, -0.345)), range(11).map(func(_k: int) -> float: return 0.040), [HomeKit.ROPE, HomeKit.CORAL, HomeKit.ROPE, HomeKit.SEA][i], 6, 12)
	m.stuff = ""


## What carries the great wheel. The wheel itself moves, and is drawn below.
static func _walk_wheel(m: MeshKit) -> void:
	m.stuff = "wood"
	for z: float in [-1.0, 1.0]:
		m.part(1 if z < 0.0 else 2, "post")
		m.stick(Vector3(-1.30, 0, z * 0.40), Vector3(-1.30, 0.92, z * 0.03), 0.046, DARK, 6)
	m.part(3, "lay")
	m.box(Vector3(-1.30, 0.92, 0), Vector3(0.10, 0.19, 0.19), DARK.lightened(0.08), Vector3.ZERO, 0.010)
	m.stuff = ""


## The hooks are turned by a small crank wheel, until there is a great one.
static func _rope_walk_up__wheel(m: MeshKit, n: int) -> void:
	if n >= 4:
		ship_wheel(m, Transform3D(Basis(Vector3.UP, PI * 0.5), WHEEL), 0.44)
		return
	m.stuff = "wood"
	m.tube(range(15).map(func(k: int) -> Vector3: return WHEEL + Vector3(0, cos(k * TAU / 14.0) * 0.25, sin(k * TAU / 14.0) * 0.25)), range(15).map(func(_k: int) -> float: return 0.028), DARK.lightened(0.06), 5, 14)
	for i in 4:
		var way := Vector3(0, cos(i * PI * 0.5), sin(i * PI * 0.5))
		m.stick(WHEEL, WHEEL + way * 0.25, 0.018, WOOD, 6)
	m.stick(WHEEL + Vector3(0.18, 0, 0), WHEEL + Vector3(-0.03, 0, 0), 0.030, DARK, 7)
	m.stick(WHEEL + Vector3(0.02, 0.21, 0), WHEEL + Vector3(-0.10, 0.21, 0), 0.026, HomeKit.CORAL, 8)
	m.stuff = ""


## Three strands from the hooks, laid into one on the way to the sledge, thicker the more there is. Done, it lies in coils.
static func _on_the_walk(m: MeshKit, size: int, done: bool) -> void:
	if done:
		for i in size * 2:
			coil(m, Vector3([0.0, -0.44, 0.44][i / 4] if i < 8 else 0.0, 0.04 + (i % 4) * 0.060, 0.33), 0.17, i * 1.7, 0.032)
		return
	m.stuff = "rope"
	var thick := 0.013 + 0.004 * size
	var meet := Vector3(0.10, 0.865, 0)
	for i in 3:
		var from := _hook(i) + Vector3(0.05, -0.04, 0)
		m.tube([from, from.lerp(meet, 0.5) + Vector3(0, -0.025, 0), meet], [thick, thick, thick], m.vary(STRAW, 0.06), 6, 8)
	for i in 3:
		m.tube(range(31).map(func(k: int) -> Vector3:
			var a := k * TAU * 5.0 / 30.0 + i * TAU / 3.0
			return meet.lerp(Vector3(0.97, 0.835, 0), k / 30.0) + Vector3(0, cos(a), sin(a)) * thick * 0.95), range(31).map(func(_k: int) -> float: return thick), m.vary(HomeKit.ROPE, 0.04), 5, 30)
	m.stuff = "wood"
	m.tube([meet + Vector3(-0.10, 0, 0), meet + Vector3(-0.02, 0, 0), meet + Vector3(0.09, 0, 0)], [0.075, 0.085, 0.030], HomeKit.CORAL, 12, 6)
	m.stuff = ""


# --- The water wheel --------------------------------------------------------------------------------------------------


static func _water_wheel_up(m: MeshKit, n: int, _of: int) -> void:
	match n:
		1: _wheel_basin(m)
		2: _wheel_mast(m)
		3: _wheel_tank(m)
		4: _wheel_belt(m)


## A pool of bricks, and two trestles that carry the axle over it.
static func _wheel_basin(m: MeshKit) -> void:
	for side in 4:
		m.xf = Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO)
		m.part(1, "set")
		_bricks(m, Vector3(-0.10, 0.12, 0.86), Vector3(1.72, 0.24, 0.18), 2, 5)
		m.part(2, "lay")
		m.stuff = "stone"
		for i in 3:
			m.box(Vector3(-0.67 + i * 0.555, 0.262, 0.855), Vector3(0.540, 0.050, 0.245), m.vary(HomeKit.STONE, 0.05), Vector3.ZERO, 0.010)
	m.xf = Transform3D.IDENTITY
	m.part(3, "shape")
	m.stuff = "smooth"
	m.surf(8, 8, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 1.52, 0.205 + 0.006 * sin(u * 11.0 + v * 7.0), (0.5 - v) * 1.52),
			func(u: float, v: float, _p: Vector3) -> Color: return Color("7fd0d2").lerp(Color("3fa2b4"), 0.75 * (1.0 - 1.6 * maxf(absf(u - 0.5), absf(v - 0.5)))), false, true)
	m.stuff = "wood"
	for s: float in [-1.0, 1.0]:
		m.part(4 if s < 0.0 else 5, "post")
		for x: float in [-1.0, 1.0]:
			m.stick(Vector3(x * 0.46, 0.0, s * 0.43), Vector3(x * 0.035, AXLE.y + 0.05, s * 0.36), 0.052, DARK, 7)
		m.stick(Vector3(-0.31, 0.42, s * 0.412), Vector3(0.31, 0.42, s * 0.412), 0.034, WOOD, 6)
		m.box(Vector3(0, AXLE.y - 0.02, s * 0.36), Vector3(0.20, 0.12, 0.10), WOOD.lightened(0.10), Vector3.ZERO, 0.010)
	m.stuff = ""


## What turns: two rims, eight spokes to each, and boards between them that dip into the water.
static func _water_wheel_up__wheel(m: MeshKit, n: int) -> void:
	m.stuff = "wood"
	for z: float in [-0.20, 0.20]:
		for ring: Array in [[0.76, 0.042, DARK.lightened(0.10)], [0.50, 0.026, WOOD]]:
			m.tube(range(25).map(func(k: int) -> Vector3: return AXLE + Vector3(cos(k * TAU / 24.0) * ring[0], sin(k * TAU / 24.0) * ring[0], z)), range(25).map(func(_k: int) -> float: return ring[1]), ring[2], 5, 24)
		for i in 8:
			var way := Vector3(cos((i + 0.5) * TAU / 8.0), sin((i + 0.5) * TAU / 8.0), 0)
			m.stick(AXLE + Vector3(0, 0, z) + way * 0.08, AXLE + Vector3(0, 0, z) + way * 0.76, 0.024, WOOD, 5)
	for i in 12:
		var a := i * TAU / 12.0
		m.box(AXLE + Vector3(cos(a) * 0.715, sin(a) * 0.715, 0), Vector3(0.22, 0.030, 0.37), m.vary(PLANK, 0.07), Vector3(0, 0, a + 0.30), 0.005)
	m.stick(AXLE + Vector3(0, 0, -0.44), AXLE + Vector3(0, 0, 0.44 if n < 4 else 0.70), 0.046, DARK, 9)
	m.stuff = "smooth"
	for z: float in [-0.20, 0.20]:
		m.ball(AXLE + Vector3(0, 0, z), Vector3(0.125, 0.125, 0.055), HomeKit.CORAL, 12, 6)
	if n >= 4:  # The wheel the belt runs on.
		m.stuff = "wood"
		_pulley(m, AXLE + Vector3(0, 0, 0.60), 0.24, PLANK)
	m.stuff = ""


## A grooved wheel that faces +z.
static func _pulley(m: MeshKit, at: Vector3, radius: float, color: Color) -> void:
	m.tube([at + Vector3(0, 0, -0.055), at + Vector3(0, 0, -0.050), at + Vector3(0, 0, -0.012), at + Vector3(0, 0, 0.012), at + Vector3(0, 0, 0.050), at + Vector3(0, 0, 0.055)],
			[0.02, radius, radius * 0.84, radius * 0.84, radius, 0.02], color, 14, 5)
	m.ball(at + Vector3(0, 0, 0.055), Vector3(radius * 0.24, radius * 0.24, 0.025), HomeKit.BRASS, 8, 4)


## A mast at the back with a pulley near its top, and a wooden chute from the wheel into the buckets.
static func _wheel_mast(m: MeshKit) -> void:
	m.stuff = "wood"
	m.part(1, "post")
	m.stick(Vector3(MAST.x, 0, MAST.z), Vector3(MAST.x, 2.24, MAST.z), 0.055, DARK, 8)
	m.stick(Vector3(MAST.x + 0.50, 0.26, MAST.z), Vector3(MAST.x + 0.03, 1.10, MAST.z), 0.032, WOOD, 6)
	m.part(2, "lay")
	for edge: Array in [[Vector3(0, 0, 0), 0.17, 0.03], [Vector3(0, 0.045, 0.08), 0.025, 0.10], [Vector3(0, 0.045, -0.08), 0.025, 0.10]]:
		HomeKit.plank(m, Vector3(-0.10, 1.71, -0.50) + edge[0], Vector3(MAST.x + 0.08, 1.60, MAST.z + 0.17) + edge[0], edge[1], edge[2], WOOD.lightened(0.06))
	m.stick(Vector3(MAST.x, 1.55, MAST.z - 0.02), Vector3(MAST.x + 0.09, 1.55, MAST.z + 0.26), 0.026, DARK, 6)
	m.stick(Vector3(-0.24, 0.24, -0.86), Vector3(-0.24, 1.66, -0.56), 0.030, DARK, 6)
	m.part(3, "hang")
	_pulley(m, Vector3(MAST.x, MAST.y, MAST.z + 0.085), 0.125, HomeKit.CORAL)
	m.part(4, "rope")
	HomeKit.binding(m, Vector3(MAST.x, 1.10, MAST.z), 0.066, 0.12, 4)
	HomeKit.binding(m, Vector3(MAST.x, 1.55, MAST.z), 0.066, 0.09, 3)
	m.stuff = "smooth"
	m.ball(Vector3(MAST.x, 2.25, MAST.z), 0.062, HomeKit.BRASS, 9, 6)
	m.stuff = ""


## A second mast, and a tub between the two of them, so that there is always enough for a long way.
static func _wheel_tank(m: MeshKit) -> void:
	m.stuff = "wood"
	m.part(1, "post")
	m.stick(Vector3(LONG.x, 0, LONG.z), Vector3(LONG.x, 2.24, LONG.z), 0.055, DARK, 8)
	m.part(2, "lay")
	m.stick(Vector3(MAST.x, 1.24, MAST.z), Vector3(LONG.x, 1.24, LONG.z), 0.045, DARK, 7)
	m.part(3, "shape")
	m.stuff = "boards"
	var tub := Vector3(0.40, 1.28, -0.80)
	for i in 12:
		var a := i * TAU / 12.0
		var out := Vector3(cos(a), 0, sin(a))
		m.box(tub + out * 0.165 + Vector3(0, 0.20, 0), Vector3(0.028, 0.40, 0.094), m.vary(PLANK, 0.08), Vector3(0, -a, 0), 0.003)
	m.stuff = "smooth"
	m.ball(tub + Vector3(0, 0.345, 0), Vector3(0.155, 0.012, 0.155), Color("7fd0d2"), 12, 4)
	m.part(4, "rope")
	for y: float in [0.09, 0.31]:
		m.stuff = "iron"
		m.tube(range(17).map(func(k: int) -> Vector3: return tub + Vector3(cos(k * TAU / 16.0) * 0.184, y, sin(k * TAU / 16.0) * 0.184)), range(17).map(func(_k: int) -> float: return 0.013), HomeKit.IRON, 4, 16)
	m.stuff = "wood"
	m.part(5, "hang")
	_pulley(m, Vector3(LONG.x, LONG.y, LONG.z + 0.085), 0.125, HomeKit.SEA)
	m.part(6, "rope")
	HomeKit.binding(m, Vector3(LONG.x, 1.24, LONG.z), 0.066, 0.12, 4)
	HomeKit.binding(m, Vector3(MAST.x, 1.24, MAST.z), 0.066, 0.10, 3)
	m.stuff = "smooth"
	m.ball(Vector3(LONG.x, 2.25, LONG.z), 0.062, HomeKit.BRASS, 9, 6)
	m.stuff = ""


## A post on a foot of stones, with the wheel that sends the belt on to the saw.
static func _wheel_belt(m: MeshKit) -> void:
	m.part(1, "set")
	m.stuff = "stone"
	for i in 5:
		var a := i * TAU / 5.0 + 0.3
		m.ball(Vector3(TURNS.x + cos(a) * 0.10, 0.33, 0.85 + sin(a) * 0.075), Vector3(0.085, 0.065, 0.075), m.vary(HomeKit.STONE, 0.06), 8, 5, 0.05)
	m.part(2, "post")
	m.stuff = "wood"
	m.stick(Vector3(TURNS.x, 0.25, 0.85), Vector3(TURNS.x, TURNS.y + 0.16, 0.85), 0.050, DARK, 8)
	m.stick(Vector3(TURNS.x, TURNS.y, 0.86), Vector3(TURNS.x, TURNS.y, 0.60), 0.030, DARK, 7)
	m.part(3, "hang")
	_pulley(m, Vector3(TURNS.x, TURNS.y, 0.60), 0.13, HomeKit.CORAL)
	m.part(4, "rope")
	m.stuff = "rope"
	for s: float in [-1.0, 1.0]:
		var side := (TURNS - Vector3(AXLE.x, AXLE.y, TURNS.z)).normalized().cross(Vector3.BACK) * s
		m.stick(Vector3(AXLE.x, AXLE.y, 0.60) + side * 0.215, Vector3(TURNS.x, TURNS.y, 0.60) + side * 0.118, 0.016, HomeKit.ROPE, 5)
	m.stuff = "smooth"
	m.ball(Vector3(TURNS.x, TURNS.y + 0.18, 0.85), 0.056, HomeKit.BRASS, 9, 6)
	m.stuff = ""


# --- Of rope ----------------------------------------------------------------------------------------------------------


## A sail between two tall poles and two short ones, a mat under it, and two cushions.
static func _awning(m: MeshKit) -> void:
	var corners := [Vector3(-1.24, 2.12, 0.74), Vector3(1.24, 2.12, 0.74), Vector3(1.24, 1.90, -0.76), Vector3(-1.24, 1.90, -0.76)]
	m.part(1, "post")
	m.stuff = "wood"
	for c: Vector3 in corners:
		m.stick(Vector3(c.x * 1.03, 0, c.z * 1.06), Vector3(c.x, c.y + 0.10, c.z), 0.040, HomeKit.PALE_WOOD, 9)
		m.ball(Vector3(c.x, c.y + 0.12, c.z), 0.052, HomeKit.BRASS, 9, 6)
	m.part(2, "drape")
	m.stuff = "cloth"
	m.sway = 0.012
	var paint := func(u: float, _v: float, _p: Vector3) -> Color: return HomeKit.CORAL if int(clampf(u, 0.0, 0.999) * 9.0) % 2 == 0 else HomeKit.CANVAS
	for top: bool in [true, false]:
		m.surf(36, 10, func(u: float, v: float) -> Vector3:
			var at: Vector3 = (corners[0] as Vector3).lerp(corners[1], u).lerp((corners[3] as Vector3).lerp(corners[2], u), v)
			var in_u := 4.0 * u * (1.0 - u)
			var in_v := 4.0 * v * (1.0 - v)
			at.y += -0.05 * in_u * in_v - 0.03 * in_u + (0.0 if top else 0.030)
			at.z += (0.5 - v) * -0.20 * in_u  # The edges are drawn in between the corners.
			at.x += (0.5 - u) * 0.16 * in_v
			return at, paint, false, top)
	m.sway = 0.0
	m.part(3, "rope")
	m.stuff = "rope"
	for i in 4:
		var c: Vector3 = corners[i]
		m.tube(range(9).map(func(k: int) -> Vector3: return Vector3(c.x + cos(k * TAU / 8.0) * 0.050, c.y + 0.01, c.z + sin(k * TAU / 8.0) * 0.050)), range(9).map(func(_k: int) -> float: return 0.018), HomeKit.ROPE, 5, 8)
		m.stick(Vector3(c.x, c.y + 0.02, c.z), Vector3(signf(c.x) * 1.44, 0.03, signf(c.z) * 0.95), 0.012, HomeKit.ROPE, 5)
		m.stuff = "wood"
		m.stick(Vector3(signf(c.x) * 1.46, 0.0, signf(c.z) * 0.965), Vector3(signf(c.x) * 1.42, 0.09, signf(c.z) * 0.935), 0.020, DARK, 6)
		m.stuff = "rope"
	m.part(4, "lay")
	m.stuff = "straw"
	for i in 9:
		m.box(Vector3(0, 0.012, -0.52 + i * 0.130), Vector3(1.90, 0.022, 0.126), m.vary([Color("cdb06a"), Color("b99a58")][i % 2], 0.04), Vector3.ZERO, 0.003)
	m.stuff = ""
	HomeKit.cushion(m, Vector3(-0.42, 0.024, 0.02), Vector3(0.52, 0.17, 0.44), HomeKit.SEA, HomeKit.CREAM)
	HomeKit.cushion(m, Vector3(0.48, 0.024, 0.02), Vector3(0.52, 0.17, 0.44), HomeKit.GOLD, HomeKit.CREAM, 0.12)


## A net slung between four posts, deep in the middle, with a pillow at one end for each of two.
static func _net_bed(m: MeshKit) -> void:
	var corners := [Vector3(-1.26, 0.80, -0.78), Vector3(1.26, 0.80, -0.78), Vector3(1.26, 0.80, 0.78), Vector3(-1.26, 0.80, 0.78)]
	var at := func(u: float, v: float) -> Vector3:  # From 0 to 1 along and across.
		var x := u * 2.0 - 1.0
		var z := v * 2.0 - 1.0
		return Vector3(x * (1.10 - 0.05 * (1.0 - z * z)), 0.70 - 0.16 * (1.0 - pow(x, 4.0)) - 0.18 * (1.0 - pow(absf(x), 2.4)) * (1.0 - pow(absf(z), 2.4)) - 0.04 * (1.0 - z * z), z * (0.71 - 0.04 * (1.0 - x * x)))
	m.part(1, "post")
	m.stuff = "wood"
	for c: Vector3 in corners:
		m.stick(Vector3(c.x * 0.97, 0, c.z * 0.95), Vector3(c.x, 0.92, c.z), 0.066, m.vary(DARK, 0.03), 10)
		m.ball(Vector3(c.x, 0.925, c.z), Vector3(0.068, 0.024, 0.068), HomeKit.PALE_WOOD, 10, 4)
	m.part(2, "rope")
	m.stuff = "rope"
	for i in 4:
		m.tube([corners[i] + Vector3(0, 0.02, 0), (at.call([0.0, 1.0, 1.0, 0.0][i], [0.0, 0.0, 1.0, 1.0][i]) + corners[i]) * 0.5 + Vector3(0, -0.01, 0), at.call([0.0, 1.0, 1.0, 0.0][i], [0.0, 0.0, 1.0, 1.0][i])], [0.030, 0.026, 0.030], HomeKit.ROPE, 6, 4)
		m.tube(range(9).map(func(k: int) -> Vector3: return corners[i] + Vector3(cos(k * TAU / 8.0) * 0.076, 0.02, sin(k * TAU / 8.0) * 0.076)), range(9).map(func(_k: int) -> float: return 0.026), HomeKit.ROPE, 5, 8)
	for v: float in [0.0, 1.0]:
		m.tube(range(11).map(func(k: int) -> Vector3: return at.call(k / 10.0, v)), range(11).map(func(_k: int) -> float: return 0.030), HomeKit.ROPE, 6, 10)
	for u: float in [0.0, 1.0]:
		m.tube(range(7).map(func(k: int) -> Vector3: return at.call(u, k / 6.0)), range(7).map(func(_k: int) -> float: return 0.030), HomeKit.ROPE, 6, 6)
	m.part(3, "rope")
	for i in range(1, 7):
		m.tube(range(8).map(func(k: int) -> Vector3: return at.call(k / 7.0, i / 7.0)), range(8).map(func(_k: int) -> float: return 0.0135), HomeKit.ROPE.darkened(0.05), 4, 7)
	m.part(4, "rope")
	for i in range(1, 12):
		m.tube(range(7).map(func(k: int) -> Vector3: return at.call(i / 12.0, k / 6.0)), range(7).map(func(_k: int) -> float: return 0.0135), HomeKit.ROPE, 4, 7)
	m.stuff = ""
	m.part(5, "drape")
	for z: float in [-0.34, 0.34]:
		HomeKit.cushion(m, Vector3(-0.87, 0.49, z), Vector3(0.28, 0.12, 0.44), HomeKit.CORAL, HomeKit.CREAM)


## How high the boards of the hanging bridge are, and how far along: k from -1 to 1.
static func _hangs(k: float) -> Vector3:
	return Vector3(k * 1.12, 0.40 + 0.17 * k * k, 0)


## Boards on two ropes between two gates, with a rope on either side to hold on to.
static func _hanging_bridge(m: MeshKit) -> void:
	m.stuff = "stone"
	m.part(1, "set")
	for x: float in [-1.0, 1.0]:
		m.box(Vector3(x * 1.37, 0.11, 0), Vector3(0.24, 0.22, 0.66), HomeKit.STONE, Vector3.ZERO, 0.02)
		m.box(Vector3(x * 1.26, 0.27, 0), Vector3(0.24, 0.54, 0.60), HomeKit.STONE.darkened(0.06), Vector3.ZERO, 0.02)
	m.stuff = "wood"
	m.part(2, "post")
	for x: float in [-1.18, 1.18]:
		for z: float in [-0.36, 0.36]:
			m.stick(Vector3(x, 0, z), Vector3(x * 1.02, 1.28, z), 0.052, DARK, 9)
			m.ball(Vector3(x * 1.02, 1.29, z), 0.060, HomeKit.CORAL, 9, 6)
	m.stuff = "rope"
	m.part(3, "rope")
	for z: float in [-0.27, 0.27]:
		m.tube(range(11).map(func(i: int) -> Vector3: return _hangs(i / 5.0 - 1.0) + Vector3(0, -0.035, z)), range(11).map(func(_i: int) -> float: return 0.024), HomeKit.ROPE, 6, 12)
	m.part(5, "rope")
	for z: float in [-0.34, 0.34]:
		var rail := func(k: float) -> Vector3: return Vector3(k * 1.19, 0.86 + 0.32 * k * k, z)
		if z < 0.0:
			m.tube(range(13).map(func(i: int) -> Vector3: return rail.call(i / 6.0 - 1.0)), range(13).map(func(_i: int) -> float: return 0.026), HomeKit.ROPE, 6, 14)
		else:  # In front it comes down to the boards on either side of whoever sits in the middle with their feet over the edge.
			for s: float in [-1.0, 1.0]:
				m.tube([rail.call(s), rail.call(s * 0.74), rail.call(s * 0.50) + Vector3(0, -0.05, 0), _hangs(s * 0.34) + Vector3(0, 0.02, z * 0.90)], [0.026, 0.026, 0.026, 0.024], HomeKit.ROPE, 6, 9)
		for i in 7:
			var k := (i - 3) / 3.6
			if z > 0.0 and i in [2, 3, 4]:
				continue
			m.stick(_hangs(k) + Vector3(0, -0.02, z * 0.88), rail.call(k), 0.013, HomeKit.ROPE, 5)
		for x: float in [-1.18, 1.18]:
			m.tube(range(9).map(func(k: int) -> Vector3: return Vector3(x * 1.017 + cos(k * TAU / 8.0) * 0.060, 1.17, z * 1.055 + sin(k * TAU / 8.0) * 0.060)), range(9).map(func(_k: int) -> float: return 0.022), HomeKit.ROPE, 5, 8)
	m.stuff = "boards"
	m.part(4, "lay")
	for i in 13:
		var k := (i - 6) / 6.35
		m.box(_hangs(k) + Vector3(0, 0.005, 0), Vector3(0.150, 0.036, 0.66), m.vary(PLANK, 0.07), Vector3(0, 0.02 * (i % 3 - 1), atan(0.34 * k / 1.12)), 0.005)
	m.stuff = ""
