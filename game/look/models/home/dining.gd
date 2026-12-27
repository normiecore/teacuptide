extends RefCounted
## A table to eat at, a chair to eat from, and the cupboard the good plates live in. See FurnitureModels for what these
## constants mean.

const Kit := preload("res://look/models/home/kitchen.gd")

const HEIGHT := {"dining_table": 0.70, "round_table": 0.70, "long_dining_table": 0.70, "dining_chair": 1.02, "dish_cupboard": 1.74}
const SEATS := {"dining_chair": [[Vector3(0, 0.23, 0.10), 0.0, "sit"]]}
const UNDER := {"dining_table": [0.94, 0.46, 0.80], "round_table": [0.46, 0.46, 0.80], "long_dining_table": [1.42, 0.46, 0.80], "dining_chair": [0.36, 0.36, 0.70], "dish_cupboard": [0.47, 0.36, 0.88]}
const TOUCH := {
	"round_table": [Vector3(0, 0.70, 0.20), Vector3(0, 0.70, -0.20), Vector3(0, 0.3, 0)],
	"long_dining_table": [Vector3(-0.95, 0.70, 0.235), Vector3(0, 0.70, 0.235), Vector3(0.95, 0.70, 0.235), Vector3(-0.95, 0.70, -0.235), Vector3(0, 0.70, -0.235), Vector3(0.95, 0.70, -0.235), Vector3(-0.6, 0.3, 0), Vector3(0.6, 0.3, 0)],
	"dining_table": [Vector3(-0.47, 0.70, 0.235), Vector3(0.47, 0.70, 0.235), Vector3(-0.47, 0.70, -0.235), Vector3(0.47, 0.70, -0.235), Vector3(0, 0.66, 0), Vector3(0, 0.3, 0)],
	"dining_chair": [Vector3(0, 0.45, 0), Vector3(0, 0.85, -0.2)],
	"dish_cupboard": [Vector3(0, 0.3, 0.2), Vector3(0, 0.9, 0), Vector3(0, 1.4, 0)],
}
const PAINT := {"dining_table": HomeKit.CORAL, "round_table": HomeKit.CORAL, "long_dining_table": HomeKit.CORAL, "dining_chair": HomeKit.CORAL, "dish_cupboard": HomeKit.SEA}
const MATTER := {"dining_table": "wood", "round_table": "wood", "long_dining_table": "wood", "dining_chair": "wood", "dish_cupboard": "wood"}

const TOP := 0.685  ## How high the table is.
const SLOTS := {
	"round_table": [Vector3(0, TOP, 0.215), Vector3(0, TOP, -0.215)],
	"long_dining_table": [Vector3(-0.95, TOP, 0.235), Vector3(0, TOP, 0.235), Vector3(0.95, TOP, 0.235), Vector3(-0.95, TOP, -0.235), Vector3(0, TOP, -0.235), Vector3(0.95, TOP, -0.235)],
	"dining_table": [Vector3(-0.47, TOP, 0.235), Vector3(0.47, TOP, 0.235), Vector3(-0.47, TOP, -0.235), Vector3(0.47, TOP, -0.235)],
	"tiled_table": [Vector3(-0.47, TOP, 0.215), Vector3(0.47, TOP, 0.215), Vector3(-0.47, TOP, -0.215), Vector3(0.47, TOP, -0.215)],  # Drawn in inlay.gd.
	"dish_cupboard": [Vector3(-0.21, 1.31, -0.09), Vector3(0.21, 1.31, -0.09), Vector3(-0.21, 0.90, -0.05), Vector3(0.21, 0.90, -0.05), Vector3(-0.21, 0.475, 0.08), Vector3(0.21, 0.475, 0.08)],
}
const SILVER := Color("d3d8de")
const PLATE := 1.08  ## How much larger a mended plate is on the table than on the tray.
const FULL := 0.88  ## And how large a plain bowl is there.


# --- What is on them --------------------------------------------------------------------------------------------------


static func state(thing: Dictionary, sim: Sim) -> String:
	match thing.id:
		"dining_table", "round_table", "long_dining_table", "tiled_table":
			var pot := Tea.pot_on(thing)
			var tea := "" if pot.is_empty() else Sim.look_key(pot)
			if Holds.count(thing) == 0:
				return tea
			return tea + str(Holds.on(thing).map(func(dish: Variant) -> Array:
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
	_stand_pot(node, thing, look)
	var laid := has_cutlery(sim)
	for i in on.size():
		if on[i] != null and int(on[i].get("done", 0)) < 3:
			_serve(look, node, on[i], Meals.ware_of(sim, on[i]), SLOTS[thing.id][i], i < on.size() / 2, laid)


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
	for i in CUP_TINTS.size():
		tea_cup(i)
	for id: String in Kitchen.dishes():
		if Meals.served_in(id) != "cup":
			FoodModels.contents(id)


# --- The table --------------------------------------------------------------------------------------------------------


## Two broad feet joined by a beam, round-cornered boards on top, and a woven runner with a fringe down the middle.
static func _dining_table(m: MeshKit) -> void:
	_long(m, 1.90, [-0.62, 0.62])


static func _long_dining_table(m: MeshKit) -> void:
	_long(m, 2.88, [-1.08, 0.0, 1.08])


## A table `wide` metres long, with a foot at each of `feet`.
static func _long(m: MeshKit, wide: float, feet: Array[float]) -> void:
	for x in feet:
		m.part(1 if x < 0.0 else 2, "post")
		Kit.slab(m, Vector3(x, 0.045, 0), Vector3(0.13, 0.09, 0.66), HomeKit.DARK_WOOD, 4.0, Vector3.ZERO, 14)
		m.tube([Vector3(x, 0.07, 0), Vector3(x, 0.17, 0), Vector3(x, 0.30, 0), Vector3(x, 0.46, 0), Vector3(x, 0.60, 0)], [0.075, 0.095, 0.060, 0.075, 0.060], HomeKit.WOOD, 10, 10)
		m.tube([Vector3(x, 0.595, -0.30), Vector3(x, 0.585, 0), Vector3(x, 0.595, 0.30)], [0.032, 0.045, 0.032], HomeKit.DARK_WOOD, 8, 4)
	m.part(3, "lay")
	m.tube([Vector3(feet[0], 0.30, 0), Vector3(0, 0.285, 0), Vector3(feet[-1], 0.30, 0)], [0.034, 0.030, 0.034], HomeKit.DARK_WOOD, 8, 6)
	m.part(4, "lay")
	for i in 3:  # Three broad boards, the outer ones with rounded corners.
		var z := (i - 1) * 0.302
		Kit.slab(m, Vector3(0, 0.652, z), Vector3(wide if i == 1 else wide - 0.04, 0.062, 0.300), Kit.grain(m, Color("c99b63") if i % 2 else Color("bf9059")), 9.0 if i == 1 else 5.0, Vector3.ZERO, 26)
	m.part(5, "drape")
	var cloth := HomeKit.CORAL
	var end := wide * 0.5 - 0.005
	for back in 2:  # It hangs over both ends.
		m.surf(12, roundi(18 * wide / 1.9), func(u: float, v: float) -> Vector3:
			var x := lerpf(-end - 0.115, end + 0.115, v)
			var over := maxf(0.0, absf(x) - end)
			return Vector3(signf(x) * (minf(absf(x), end) + 0.10 * over), TOP + 0.001 - over * 1.45 - 0.004 * back, lerpf(-0.105, 0.105, u if back == 0 else 1.0 - u)), func(_u: float, v: float, p: Vector3) -> Color:
				return HomeKit.CREAM if absf(absf(p.z) - 0.0725) < 0.012 or absf(absf(v - 0.5) * (end + 0.115) * 2.0 - end * 0.897) < 0.0424 else cloth, false, false)
	for s: float in [-1.0, 1.0]:
		for i in 6:
			var at := Vector3(s * (end + 0.013), TOP - 0.163, -0.09 + i * 0.036)
			m.stick(at, at + Vector3(s * 0.004, -0.045, 0), 0.006, HomeKit.CREAM, 4)


## For two: a round top on one turned foot, with a small round cloth in the middle.
static func _round_table(m: MeshKit) -> void:
	m.part(1, "post")
	for i in 3:
		var way := Vector3(cos(i * TAU / 3.0 + 0.5), 0, sin(i * TAU / 3.0 + 0.5))
		m.tube([way * 0.34 + Vector3(0, 0.035, 0), way * 0.20 + Vector3(0, 0.075, 0), Vector3(0, 0.16, 0)], [0.036, 0.042, 0.050], HomeKit.DARK_WOOD, 8, 5)
	m.tube([Vector3(0, 0.10, 0), Vector3(0, 0.20, 0), Vector3(0, 0.32, 0), Vector3(0, 0.48, 0), Vector3(0, 0.62, 0)], [0.070, 0.092, 0.055, 0.074, 0.110], HomeKit.WOOD, 10, 10)
	m.part(2, "lay")
	HomeKit.turned(m, Vector3.ZERO, [[0.620, 0.0], [0.620, 0.440], [0.632, 0.462], [0.660, 0.470], [0.678, 0.462], [TOP, 0.445], [TOP, 0.0]], Kit.grain(m, Color("c99b63")), 32)
	m.part(3, "drape")
	HomeKit.turned(m, Vector3.ZERO, [[TOP + 0.001, 0.215], [TOP + 0.005, 0.210], [TOP + 0.005, 0.170], [TOP + 0.005, 0.150], [TOP + 0.005, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
		return HomeKit.CREAM if v > 0.38 and v < 0.62 else HomeKit.CORAL, 28)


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


# --- Tea on the table -------------------------------------------------------------------------------------------------


## Where the pot stands on each, which way its spout points and how large it is, and where there is room beside it for a
## vase no wider than VASE. Neither touches the other, nor a bowl in any of the places.
const POT_AT := {"tiled_table": [Vector3(0, TOP, 0.15), 0.0, 1.08], "dining_table": [Vector3(0, TOP, 0.15), 0.0, 1.08], "round_table": [Vector3(-0.265, TOP, 0), 0.0, 0.92], "long_dining_table": [Vector3(-0.475, TOP, 0), 0.0, 1.08]}
const VASE_AT := {"tiled_table": Vector3(0, TOP, -0.18), "dining_table": Vector3(0, TOP, -0.18), "round_table": Vector3(0.27, TOP, 0), "long_dining_table": Vector3(0.475, TOP, 0)}
const VASE := 0.22  ## Metres across.
const POT_WIDE := 0.152  ## From the middle of the pot to its side.
const SPOUT := Vector3(0.235, 0.195, 0)  ## Its tip, from the middle of the foot.
const CUP_TINTS := [Color("d9694f"), Color("e3ae45"), Color("3f7f9f"), Color("5f9560"), Color("a8567a"), Color("4f93a8")]
const CUP_DEEP := [0.034, 0.108]  ## How high the tea stands in a cup: the last of it, and full.
const CUP_WIDE := [0.046, 0.0605]  ## And how wide the cup is there.


## What stands on the table to pour from, about the middle of its foot.
static func pot_of(pot: Dictionary) -> ArrayMesh:
	if pot.id == ClayThings.TEAPOT:
		return PotteryModels.of(pot)
	return FurnitureModels.part("tea_tray", "pot", FurnitureModels.dye_of(pot))


static func _shape(thing: Dictionary) -> Dictionary:
	return preload("res://look/models/home/craft.gd").shape_of(thing)


## Where tea leaves it, and how much smaller than usual it stands here so that one from the wheel fits between the cups.
static func spout_of(pot: Dictionary) -> Vector3:
	return PotteryModels.spout(pot.id, _shape(pot)) if pot.get("id") == ClayThings.TEAPOT else SPOUT


static func fits(pot: Dictionary) -> float:
	return minf(1.0, POT_WIDE / PotteryModels.size_of(pot.id, _shape(pot)).x) if pot.get("id") == ClayThings.TEAPOT else 1.0


static func _stand_pot(node: Node3D, thing: Dictionary, look: Look) -> void:
	var pot := Tea.pot_on(thing)
	if pot.is_empty():
		return
	var at: Array = POT_AT[thing.id]
	var holder := Node3D.new()
	holder.name = "teapot"
	holder.transform = Transform3D(Basis(Vector3.UP, at[1]).scaled(Vector3.ONE * at[2] * fits(pot)), at[0])
	holder.set_meta("stays", true)
	node.add_child(holder)
	look.put_mesh(pot_of(pot), holder, Vector3.ZERO if pot.id == ClayThings.TEAPOT else Vector3(0.15, -0.255, 0))


## A small glazed cup on its saucer, about the middle of the saucer's foot, with the handle to +x.
static func tea_cup(i: int) -> ArrayMesh:
	i = i % CUP_TINTS.size()
	var key := "tea_cup%d" % i
	if not _plain.has(key):
		var m := MeshKit.new(20 + i)
		var tint: Color = CUP_TINTS[i]
		var white := HomeKit.CREAM
		HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.050], [0.006, 0.058], [0.015, 0.098], [0.020, 0.103], [0.022, 0.098], [0.013, 0.060], [0.012, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
			return white if v > 0.5 and v < 0.78 else tint, 20)
		HomeKit.turned(m, Vector3(0, 0.012, 0), [[0.0, 0.0], [0.0, 0.032], [0.008, 0.035], [0.014, 0.046], [0.045, 0.060], [0.088, 0.066], [0.113, 0.070], [0.117, 0.067], [0.113, 0.063], [0.085, 0.060], [0.040, 0.053], [0.018, 0.038], [0.014, 0.0]], func(_u: float, v: float, p: Vector3) -> Color:
			if v > 0.52:
				return white
			return Color("b98a5c") if p.y < 0.021 else white if p.y > 0.115 else tint.darkened(0.10 * smoothstep(0.07, 0.02, p.y)), 20)
		m.tube([Vector3(0.060, 0.104, 0), Vector3(0.096, 0.104, 0), Vector3(0.108, 0.078, 0), Vector3(0.090, 0.052, 0), Vector3(0.054, 0.050, 0)], [0.009, 0.010, 0.010, 0.010, 0.009], tint, 7, 10)
		_plain[key] = m.mesh()
	return _plain[key]


## The tea in a cup, a metre across. It is drawn as wide and as high as there is tea.
static func tea_top(color: Color, cold := false) -> ArrayMesh:
	var m := MeshKit.new(30)
	HomeKit.turned(m, Vector3.ZERO, [[-0.002, 1.0], [0.0, 0.96], [0.001, 0.80], [0.001, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
		return color.lightened(0.16) if v < 0.5 else color, 18)
	if cold:  # A slice of lime.
		m.ball(Vector3(0.24, 0.002, 0.16), Vector3(0.50, 0.003, 0.50), Color("9db544"), 12, 4)
		m.ball(Vector3(0.24, 0.004, 0.16), Vector3(0.40, 0.003, 0.40), Color("eef0b8"), 12, 4)
	return m.mesh()


## How large one of the player's own cups stands at a place, so that none is wider than the plain ones.
static func cup_size(own: Dictionary) -> float:
	return minf(1.0, 0.078 / PotteryModels.size_of(own.id, _shape(own)).x)


## Where the top of the tea is in a cup that is this full, 0 to 1. `own` is one of the player's, or {}.
static func tea_in(full: float, own := {}) -> Transform3D:
	if not own.is_empty() and full > 0.0:
		var line := Pottery.outline(Pottery.tidy(_shape(own)).rings, 24)
		var up := line[-1].y * lerpf(0.26, 0.76, full)
		var grows := PotteryModels.grows_of(own.id) * cup_size(own)
		var across := (Pottery.wide_at(line, up) - Pottery.WALL * 0.6) * grows
		return Transform3D(Basis.from_scale(Vector3(across, 1.0, across)), Vector3(0, up * grows, 0))
	var wide := lerpf(CUP_WIDE[0], CUP_WIDE[1], full) if full > 0.0 else 0.0
	return Transform3D(Basis.from_scale(Vector3(wide, 1.0 if full > 0.0 else 0.0, wide)), Vector3(0, lerpf(CUP_DEEP[0], CUP_DEEP[1], full), 0))
