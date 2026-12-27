extends RefCounted
## A table to eat at, a chair to eat from, and the cupboard the good plates live in. See FurnitureModels for what these
## constants mean.

const Kit := preload("res://look/models/home/kitchen.gd")

const HEIGHT := {"dining_table": 0.70, "dining_chair": 1.02, "dish_cupboard": 1.74}
const SEATS := {"dining_chair": [[Vector3(0, 0.23, 0.10), 0.0, "sit"]]}
const UNDER := {"dining_table": [0.94, 0.46, 0.80], "dining_chair": [0.36, 0.36, 0.70], "dish_cupboard": [0.47, 0.36, 0.88]}
const TOUCH := {
	"dining_table": [Vector3(-0.47, 0.70, 0.235), Vector3(0.47, 0.70, 0.235), Vector3(-0.47, 0.70, -0.235), Vector3(0.47, 0.70, -0.235), Vector3(0, 0.66, 0), Vector3(0, 0.3, 0)],
	"dining_chair": [Vector3(0, 0.45, 0), Vector3(0, 0.85, -0.2)],
	"dish_cupboard": [Vector3(0, 0.3, 0.2), Vector3(0, 0.9, 0), Vector3(0, 1.4, 0)],
}
const PAINT := {"dining_table": HomeKit.CORAL, "dining_chair": HomeKit.CORAL, "dish_cupboard": HomeKit.SEA}
const MATTER := {"dining_table": "wood", "dining_chair": "wood", "dish_cupboard": "wood"}

const TOP := 0.685  ## How high the table is.
const SLOTS := {
	"dining_table": [Vector3(-0.47, TOP, 0.235), Vector3(0.47, TOP, 0.235), Vector3(-0.47, TOP, -0.235), Vector3(0.47, TOP, -0.235)],
	"dish_cupboard": [Vector3(-0.21, 1.31, -0.09), Vector3(0.21, 1.31, -0.09), Vector3(-0.21, 0.90, -0.05), Vector3(0.21, 0.90, -0.05), Vector3(-0.21, 0.475, 0.08), Vector3(0.21, 0.475, 0.08)],
}
const SILVER := Color("d3d8de")
const PLATE := 1.08  ## How much larger a mended plate is on the table than on the tray.
const FULL := 0.88  ## And how large a plain bowl is there.


# --- What is on them --------------------------------------------------------------------------------------------------


static func state(thing: Dictionary, sim: Sim) -> String:
	match thing.id:
		"dining_table":
			if Holds.count(thing) == 0:
				return ""
			return str(Holds.on(thing).map(func(dish: Variant) -> Array:
				var ware := Meals.ware_of(sim, dish)
				return [] if dish == null else [dish.id, int(dish.get("done", 0)), "" if ware.is_empty() else _name(ware)])) + str(has_cutlery(sim))
		"dish_cupboard": return str(Meals.out_of(sim, thing)) if Holds.count(thing) > 0 else ""
	return ""


static func _name(ware: Dictionary) -> String:
	return ware.id if ware.kind == "keepsake" else Sim.look_key(ware.item)


## Spoons and forks come out of a cupboard's drawer.
static func has_cutlery(sim: Sim) -> bool:
	return sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "dish_cupboard")


static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	if thing.id not in SLOTS:
		return
	var on := Holds.on(thing)
	if thing.id == "dish_cupboard":
		var gone := Meals.out_of(sim, thing)
		for i in on.size():
			if on[i] != null and i not in gone:
				_put_up(look, node, on[i], SLOTS.dish_cupboard[i])
		return
	var laid := has_cutlery(sim)
	for i in on.size():
		if on[i] != null and int(on[i].get("done", 0)) < 3:
			_serve(look, node, on[i], Meals.ware_of(sim, on[i]), SLOTS.dining_table[i], i < 2, laid)


static func _put_up(look: Look, node: Node3D, ware: Dictionary, at: Vector3) -> void:
	if ware.kind == "keepsake":
		Kit.stand_plate(look, node, FoodModels.keepsake(ware.id), at + Vector3(0, 0, -0.03))
	elif ware.id == "clay_plate":
		Kit.stand_plate(look, node, bowl_of(ware), at + Vector3(0, 0, -0.03))
	else:
		Kit.set_down(look, node, bowl_of(ware), at, 0.36)


static func bowl_of(ware: Dictionary) -> ArrayMesh:
	var own: Variant = ware.item.get("look") if ware.get("item") is Dictionary else null
	return PotteryModels.made(ware.id, own if own is Dictionary else {})


## One place at the table: the dish in a plain bowl, or in or on something of the player's own.
static func _serve(look: Look, node: Node3D, dish: Dictionary, ware: Dictionary, at: Vector3, near: bool, laid: bool) -> void:
	var turn := Basis.IDENTITY if near else Basis(Vector3.UP, PI)
	var empty := int(dish.get("done", 0)) >= 2
	var wanted := Meals.served_in(dish.id)
	if laid and wanted != "cup":
		look.put_mesh(cutlery(), node, at, false).transform = Transform3D(turn, at)
	var put := func(mesh: Mesh, big: float, up: float, shadow := false) -> void:
		look.put_mesh(mesh, node, at, shadow).transform = Transform3D(turn.scaled(Vector3.ONE * big), at + Vector3(0, up, 0))
	if ware.is_empty() or wanted == "cup":
		put.call(FoodModels.bowl(dish.id) if not empty else plain(wanted), FULL, 0.0, true)
		return
	var flat := 0.0  # How high food lies on it, and how large a plate it is.
	if ware.kind == "keepsake":
		put.call(FoodModels.keepsake(ware.id), PLATE, 0.0)
		flat = PlateModels.top(0.0) * PLATE
	else:
		var mesh := bowl_of(ware)
		var box := mesh.get_aabb()
		var big := (0.40 if ware.id == "clay_plate" else 0.35) / maxf(box.size.x, box.size.z)
		put.call(mesh, big, -box.position.y * big, true)
		if ware.id == "clay_bowl":
			if not empty:
				var deep := box.size.y * big
				var wide := 0.76 * (0.175 / 0.155)
				put.call(FoodModels.contents(dish.id), wide, deep * 0.80 - 0.108 * wide)
			return
		flat = (PotteryModels.well_of() - box.position.y) * big
	if wanted == "plate":
		if not empty:
			put.call(FoodModels.contents(dish.id), 0.80, flat - 0.040 * 0.80 + 0.004)
	else:  # A bowl with something of theirs under it.
		put.call(FoodModels.bowl(dish.id) if not empty else plain("bowl"), 0.66, flat)


static var _plain := {}


## A bowl, a plate or a cup with nothing left in it.
static func plain(what: String) -> ArrayMesh:
	if not _plain.has(what):
		var m := MeshKit.new(7)
		match what:
			"plate": FoodModels._plate(m)
			"cup": FoodModels._cup(m, 0.17, Color("d9c9ac"), Color("6fa0a8"))
			_: FoodModels._clay(m, Color("e4d8be"))
		_plain[what] = m.mesh()
	return _plain[what]


## A fork on the left and a spoon on the right of whoever sits there.
static func cutlery() -> ArrayMesh:
	if not _plain.has("cutlery"):
		var m := MeshKit.new(8)
		_spoon(m, Vector3(0.245, 0.010, 0.0))
		var at := Vector3(-0.245, 0.010, 0.0)
		m.tube([at + Vector3(0, 0, 0.115), at + Vector3(0, 0.004, 0.02), at + Vector3(0, 0.002, -0.05)], [0.013, 0.008, 0.010], SILVER, 6, 4)
		m.ball(at + Vector3(0, 0.004, -0.065), Vector3(0.026, 0.007, 0.022), SILVER, 9, 4)
		for x: float in [-0.018, 0.0, 0.018]:
			m.tube([at + Vector3(x, 0.004, -0.07), at + Vector3(x, 0.008, -0.13)], [0.006, 0.004], SILVER, 5, 1)
		_plain.cutlery = m.mesh()
	return _plain.cutlery


static func _spoon(m: MeshKit, at: Vector3) -> void:
	m.tube([at + Vector3(0, 0, 0.115), at + Vector3(0, 0.004, 0.02), at + Vector3(0, 0.004, -0.06)], [0.013, 0.008, 0.009], SILVER, 6, 4)
	m.ball(at + Vector3(0, 0.004, -0.095), Vector3(0.031, 0.009, 0.042), SILVER.lightened(0.15), 10, 5)


## What is held while eating at a table.
static func spoon() -> ArrayMesh:
	if not _plain.has("spoon"):
		var m := MeshKit.new(9)
		_spoon(m, Vector3(0, 0.05, 0))
		_plain.spoon = m.mesh()
	return _plain.spoon


## For the improved copies, see FurnitureModels.make_all.
static func make_more() -> void:
	for what: String in ["bowl", "plate", "cup"]:
		plain(what)
	cutlery()
	spoon()
	for id: String in Kitchen.dishes():
		if Meals.served_in(id) != "cup":
			FoodModels.contents(id)


# --- The table --------------------------------------------------------------------------------------------------------


## Two broad feet joined by a beam, round-cornered boards on top, and a woven runner with a fringe down the middle.
static func _dining_table(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.part(1 if s < 0.0 else 2, "post")
		Kit.slab(m, Vector3(s * 0.62, 0.045, 0), Vector3(0.13, 0.09, 0.66), HomeKit.DARK_WOOD, 4.0, Vector3.ZERO, 14)
		m.tube([Vector3(s * 0.62, 0.07, 0), Vector3(s * 0.62, 0.17, 0), Vector3(s * 0.62, 0.30, 0), Vector3(s * 0.62, 0.46, 0), Vector3(s * 0.62, 0.60, 0)], [0.075, 0.095, 0.060, 0.075, 0.060], HomeKit.WOOD, 10, 10)
		m.tube([Vector3(s * 0.62, 0.595, -0.30), Vector3(s * 0.62, 0.585, 0), Vector3(s * 0.62, 0.595, 0.30)], [0.032, 0.045, 0.032], HomeKit.DARK_WOOD, 8, 4)
	m.part(3, "lay")
	m.tube([Vector3(-0.62, 0.30, 0), Vector3(0, 0.285, 0), Vector3(0.62, 0.30, 0)], [0.034, 0.030, 0.034], HomeKit.DARK_WOOD, 8, 6)
	m.part(4, "lay")
	for i in 3:  # Three broad boards, the outer ones with rounded corners.
		var z := (i - 1) * 0.302
		Kit.slab(m, Vector3(0, 0.652, z), Vector3(1.90 if i == 1 else 1.86, 0.062, 0.300), Kit.grain(m, Color("c99b63") if i % 2 else Color("bf9059")), 9.0 if i == 1 else 5.0, Vector3.ZERO, 26)
	m.part(5, "drape")
	var cloth := HomeKit.CORAL
	for back in 2:  # It hangs over both ends.
		m.surf(12, 18, func(u: float, v: float) -> Vector3:
			var x := lerpf(-1.06, 1.06, v)
			var over := maxf(0.0, absf(x) - 0.945)
			return Vector3(signf(x) * (minf(absf(x), 0.945) + 0.10 * over), TOP + 0.001 - over * 1.45 - 0.004 * back, lerpf(-0.105, 0.105, u if back == 0 else 1.0 - u)), func(_u: float, v: float, p: Vector3) -> Color:
				return HomeKit.CREAM if absf(absf(p.z) - 0.0725) < 0.012 or absf(absf(v - 0.5) - 0.40) < 0.02 else cloth, false, false)
	for s: float in [-1.0, 1.0]:
		for i in 6:
			var at := Vector3(s * 0.958, TOP - 0.163, -0.09 + i * 0.036)
			m.stick(at, at + Vector3(s * 0.004, -0.045, 0), 0.006, HomeKit.CREAM, 4)


# --- The chair --------------------------------------------------------------------------------------------------------


static func _dining_chair(m: MeshKit) -> void:
	var wood := HomeKit.WOOD
	m.part(1, "post")
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.225, 0.0, 0.225), Vector3(s * 0.215, 0.20, 0.215), Vector3(s * 0.215, 0.375, 0.215)], [0.026, 0.034, 0.030], wood, 8, 4)
		m.tube([Vector3(s * 0.235, 0.0, -0.245), Vector3(s * 0.215, 0.36, -0.205), Vector3(s * 0.215, 0.70, -0.235), Vector3(s * 0.225, 0.97, -0.295)], [0.027, 0.033, 0.029, 0.022], wood, 8, 9)
		m.ball(Vector3(s * 0.226, 0.985, -0.298), 0.031, HomeKit.DARK_WOOD, 8, 6)
		m.stick(Vector3(s * 0.22, 0.17, 0.215), Vector3(s * 0.22, 0.17, -0.225), 0.015, HomeKit.DARK_WOOD, 6)
	m.stick(Vector3(-0.215, 0.24, 0.215), Vector3(0.215, 0.24, 0.215), 0.016, HomeKit.DARK_WOOD, 6)
	m.part(2, "lay")
	for i in 3:  # Three slats across the back, each a little bowed.
		var y := 0.565 + i * 0.145
		var z := -0.222 - 0.026 * i
		m.surf(12, 8, func(u: float, v: float) -> Vector3:
			var x := (v - 0.5) * 0.43
			var a := u * TAU
			var bow := 0.028 * cos((v - 0.5) * PI)
			return Vector3(x, y + sin(a) * (0.040 + 0.012 * cos((v - 0.5) * PI)), z - bow + cos(a) * 0.012), wood.lightened(0.07), true)
	Kit.slab(m, Vector3(0, 0.385, 0.005), Vector3(0.50, 0.045, 0.48), Kit.grain(m, HomeKit.PALE_WOOD), 6.0, Vector3.ZERO, 18)
	m.part(3, "hang")
	HomeKit.cushion(m, Vector3(0, 0.402, 0.015), Vector3(0.44, 0.075, 0.42), HomeKit.CORAL, HomeKit.CREAM)


# --- The cupboard -----------------------------------------------------------------------------------------------------


## Doors below, a drawer left a little open on the spoons, and open shelves above where a plate shows what is painted on it.
static func _dish_cupboard(m: MeshKit) -> void:
	var blue := HomeKit.SEA
	var pale := HomeKit.PALE_WOOD
	m.part(1, "lay")
	Kit.slab(m, Vector3(0, 0.035, -0.02), Vector3(0.86, 0.07, 0.60), HomeKit.DARK_WOOD, 8.0, Vector3.ZERO, 16)
	Kit.slab(m, Vector3(0, 0.245, -0.02), Vector3(0.88, 0.37, 0.62), blue, 12.0, Vector3.ZERO, 20)
	for s: float in [-1.0, 1.0]:  # Two doors with a raised middle, and a painted sprig on each.
		Kit.slab(m, Vector3(s * 0.212, 0.185, 0.295), Vector3(0.385, 0.215, 0.03), blue.lightened(0.10), 12.0, Vector3.ZERO, 14)
		Kit.slab(m, Vector3(s * 0.212, 0.185, 0.313), Vector3(0.27, 0.125, 0.012), HomeKit.CREAM, 6.0, Vector3.ZERO, 14)
		m.tube([Vector3(s * 0.212 - 0.07, 0.165, 0.321), Vector3(s * 0.212, 0.180, 0.323), Vector3(s * 0.212 + 0.07, 0.205, 0.321)], [0.005, 0.006, 0.004], HomeKit.LEAF, 5, 5)
		for i in 4:
			m.ball(Vector3(s * 0.212 - 0.05 + i * 0.033, 0.172 + i * 0.008 + (0.018 if i % 2 else -0.012), 0.322), Vector3(0.015, 0.011, 0.005), HomeKit.LEAF if i != 3 else HomeKit.CORAL, 6, 4)
		m.ball(Vector3(s * 0.045, 0.20, 0.325), 0.018, HomeKit.BRASS, 8, 6)
	m.part(2, "lay")  # The drawer.
	Kit.slab(m, Vector3(0, 0.365, 0.335), Vector3(0.80, 0.115, 0.04), blue.lightened(0.10), 12.0, Vector3.ZERO, 16)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.20, 0.365, 0.365), 0.019, HomeKit.BRASS, 8, 6)
	for i in 5:
		m.tube([Vector3(-0.27 + i * 0.135, 0.405, 0.285), Vector3(-0.265 + i * 0.133, 0.432, 0.335)], [0.010, 0.015], SILVER if i % 2 else HomeKit.BRASS, 6, 2)
	m.part(3, "lay")
	Kit.slab(m, Vector3(0, 0.450, -0.015), Vector3(0.94, 0.045, 0.66), Kit.grain(m, pale), 9.0, Vector3.ZERO, 22)
	for s: float in [-1.0, 1.0]:
		m.part(4 if s < 0.0 else 5, "post")
		m.surf(10, 8, func(u: float, v: float) -> Vector3:  # A side with a wave cut in its front edge.
			var y := lerpf(0.46, 1.70, v)
			var front := 0.115 + 0.045 * cos(v * TAU * 3.0) - 0.05 * v
			var a := u * TAU
			var k := pow(pow(absf(cos(a)), 6.0) + pow(absf(sin(a)), 6.0), -1.0 / 6.0)
			return Vector3(s * 0.435 + cos(a) * k * 0.024, y, (front - 0.33) * 0.5 + sin(a) * k * (front + 0.33) * 0.5), blue, true)
	m.part(6, "lay")
	for i in 5:
		Kit.slab(m, Vector3(-0.332 + i * 0.166, 1.08, -0.315), Vector3(1.24, 0.025, 0.158), m.vary(HomeKit.CREAM, 0.02), 8.0, Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT).get_euler(), 8)
	for row in 2:
		var at: Vector3 = SLOTS.dish_cupboard[row * 2]
		Kit.slab(m, Vector3(0, at.y - 0.022, -0.115), Vector3(0.86, 0.036, 0.40), Kit.grain(m, pale), 8.0, Vector3.ZERO, 16)
		m.stick(Vector3(-0.42, at.y + 0.035, 0.065), Vector3(0.42, at.y + 0.035, 0.065), 0.011, HomeKit.BRASS, 6)
	m.part(7, "lay")
	Kit.slab(m, Vector3(0, 1.715, -0.105), Vector3(0.98, 0.05, 0.50), blue.darkened(0.10), 8.0, Vector3.ZERO, 20)
