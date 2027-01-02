extends RefCounted
## Things to cook, eat and keep food with. See FurnitureModels for what these constants mean.

const WALL := -0.41  ## The face of the wall behind what hangs, as BACK in walls.gd.
const HEIGHT := {"tea_tray": 0.60, "drying_rack": 1.42, "bunch_hook": 1.72, "plate_rack": 1.14, "kitchen_counter": 1.24, "pantry": 1.62, "bread_oven": 1.62, "bread_oven_off": 1.62}
const LAMPS := {"bread_oven": [Vector3(-0.42, 0.72, 0.62), 0.75]}
const STARTS_OFF := {"bread_oven": true}
const UNDER := {"tea_tray": [0.46, 0.36, 0.72], "drying_rack": [0.46, 0.34, 0.55], "bunch_hook": [], "plate_rack": [0.46, 0.28, 0.75], "kitchen_counter": [0.96, 0.44, 0.85],
	"pantry": [0.46, 0.40, 0.85], "bread_oven": [0.98, 0.50, 0.9]}
const TOUCH := {
	"tea_tray": [Vector3(-0.12, 0.42, 0), Vector3(0.22, 0.32, 0)],
	"drying_rack": [Vector3(-0.2, 1.0, 0), Vector3(0.2, 1.0, 0), Vector3(0, 0.4, 0)],
	"bunch_hook": [Vector3(0, 1.58, WALL), Vector3(0, 1.28, WALL)],
	"plate_rack": [Vector3(0, 0.85, 0), Vector3(0, 0.35, 0.1)],
	"kitchen_counter": [Vector3(-0.55, 0.85, 0), Vector3(0.05, 0.85, 0.05), Vector3(0.55, 0.85, 0.05), Vector3(-0.4, 0.4, 0.3), Vector3(0.4, 0.4, 0.3)],
	"pantry": [Vector3(0, 0.25, 0.2), Vector3(0, 0.75, 0.1), Vector3(0, 1.25, 0)],
	"bread_oven": [Vector3(-0.42, 0.95, 0.2), Vector3(-0.42, 0.5, 0.4), Vector3(0.5, 0.6, 0)],
}
const PAINT := {"tea_tray": HomeKit.CORAL, "drying_rack": HomeKit.CORAL, "bunch_hook": HomeKit.SEA, "plate_rack": HomeKit.SEA, "kitchen_counter": HomeKit.CORAL, "pantry": HomeKit.SEA}
const MOVES := {"tea_tray": {"pot": Vector3(-0.15, 0.27, 0.0)}}
const MATTER := {"tea_tray": "wood", "drying_rack": "wood", "bunch_hook": "wood", "plate_rack": "wood", "kitchen_counter": "wood", "pantry": "wood", "bread_oven": "stone"}

## Where each thing that is put on them stands or hangs, and how large.
const SLOTS := {
	"drying_rack": [Vector3(-0.285, 1.21, 0.02), Vector3(-0.095, 1.19, 0.02), Vector3(0.095, 1.19, 0.02), Vector3(0.285, 1.21, 0.02)],
	"bunch_hook": [Vector3(-0.055, 1.52, WALL + 0.13), Vector3(0.055, 1.52, WALL + 0.13), Vector3(0.0, 1.49, WALL + 0.17)],
	"plate_rack": [Vector3(-0.21, 0.655, -0.03), Vector3(0.21, 0.655, -0.03), Vector3(-0.21, 0.165, 0.09), Vector3(0.21, 0.165, 0.09)],
	"kitchen_counter": [Vector3(0.10, 0.80, 0.06), Vector3(0.58, 0.80, 0.02)],
	"pantry": [Vector3(-0.205, 1.075, -0.10), Vector3(0.205, 1.075, -0.10), Vector3(-0.205, 0.605, 0.02), Vector3(0.205, 0.605, 0.02), Vector3(-0.205, 0.135, 0.15), Vector3(0.205, 0.135, 0.15)],
}
const CHIMNEY := Vector3(-0.42, 1.62, -0.22)
const MOUTH := Vector3(-0.42, 0.74, 0.44)
const SPOUT := Vector3(0.225, 0.20, 0.0)  ## Measured from where the pot turns.
const CUPS := [Vector3(0.235, 0.27, 0.13), Vector3(0.27, 0.27, -0.125)]


# --- Shapes for here and for the island -----------------------------------------------------------------------------------


## A board or a block with soft corners, seen from above: `size` across, thick and deep, middle at `at`. `turn` tips it.
static func slab(m: MeshKit, at: Vector3, size: Vector3, color: Variant, corner := 6.0, turn := Vector3.ZERO, sides := 20) -> void:
	var half := size * 0.5
	var spin := Basis.from_euler(turn)
	var soft := minf(0.03, minf(size.y * 0.35, minf(size.x, size.z) * 0.2))
	var rows := [[-1.0, 0.0, 0.0], [-1.0, soft, 0.0], [-1.0, 0.0, soft], [1.0, 0.0, soft], [1.0, soft * 0.3, soft * 0.3], [1.0, soft, 0.0], [1.0, 0.0, 0.0]]
	m.surf(sides, 6, func(u: float, v: float) -> Vector3:
		var i := roundi(v * 6)
		var a := (u + 0.5 / sides) * TAU
		var k := pow(pow(absf(cos(a)), corner) + pow(absf(sin(a)), corner), -1.0 / corner)
		var row: Array = rows[i]
		var out := 0.0 if i in [0, 6] else 1.0
		return at + spin * Vector3(cos(a) * k * (half.x - row[1]) * out, row[0] * (half.y - row[2]), sin(a) * k * (half.z - row[1]) * out), color, true)


## Wood with its grain, for slab().
static func grain(m: MeshKit, color: Color, along_x := true) -> Callable:
	var shift := m.rng.randf() * 9.0
	return func(_u: float, _v: float, p: Vector3) -> Color:
		return color.darkened(0.09 * (0.5 + 0.5 * sin((p.z if along_x else p.x) * 42.0 + shift + 1.4 * sin((p.x if along_x else p.z) * 4.0))))


## Those that aren't drawn as a plain open flower, and don't have a shape of their own below.
const SHAPED_AS := {"tree_fern": "nest_fern", "lilly_pilly": "coast_rosemary", "tea_tree": "coast_rosemary", "boronia": "coast_rosemary", "white_boronia": "coast_rosemary"}
const PETALS := {"fan_flower": "9a7be0", "beach_hibiscus": "f3c548", "tea_tree": "fbe9ee", "boronia": "dc5a86", "white_boronia": "f7f1e6"}  ## Of those that no colour is made from.


## A flower or a few leaves on a stem from `at` towards `way`, `long` long. What has been dried has gone darker and thinner.
static func stem(m: MeshKit, id: String, at: Vector3, way: Vector3, long: float, dried := false, size := 1.0) -> void:
	var up := way.normalized()
	var turn := Basis(Quaternion(Vector3.UP, up)) if up.y > -0.99 else Basis(Vector3.RIGHT, PI)
	var petal := Color(Wardrobe.dyes().get(id, PETALS.get(id, "6f9a50")))
	var leaf := Color("5f9a50")
	if dried:
		petal = petal.lerp(Color("a5743f"), 0.38).darkened(0.05)
		leaf = Color("94905a")
	var from := m.xf
	m.xf = from * Transform3D(turn, at)
	var thin := 0.85 if dried else 1.0
	var top := Vector3(0.0, long, 0.0)
	m.tube([Vector3.ZERO, Vector3(0.008, long * 0.5, 0), top], [0.008, 0.007, 0.006], leaf.darkened(0.15), 4, 3)
	id = Crosses.like(id)  # Its colour is its own already.
	match SHAPED_AS.get(id, id):
		"sea_spinach", "nest_fern", "silver_grass":
			for i in 5:
				var a := i * 2.4
				var wide: float = {"sea_spinach": 0.055, "nest_fern": 0.040, "tree_fern": 0.034, "silver_grass": 0.018}[id]
				var tip := leaf.lightened(0.25) if id != "silver_grass" else (Color("d9d2b4") if not dried else Color("cbb98a"))
				_leaf(m, Vector3(0, long * (0.45 + 0.12 * i), 0), Vector3(cos(a) * 0.55, 0.85, sin(a) * 0.55) * 0.17 * size, wide * size * thin, leaf, tip)
		"coast_rosemary":
			for i in 6:
				var a := i * 2.4
				_leaf(m, Vector3(0, long * (0.35 + 0.12 * i), 0), Vector3(cos(a) * 0.7, 0.7, sin(a) * 0.7) * 0.085 * size, 0.016 * size, leaf.lerp(Color("8aa08a"), 0.5), leaf)
			for i in 4:
				var a := i * 1.9
				m.ball(Vector3(cos(a) * 0.022, long * (0.72 + 0.09 * i), sin(a) * 0.022) * Vector3(size, 1, size), 0.022 * size * thin, petal, 6, 4)
		"banksia", "grass_tree", "ginger":
			var tall := 0.10 if id != "grass_tree" else 0.17
			for i in 4:  # One fat head in rings.
				m.ball(top + Vector3(0, (i / 3.0 - 0.35) * tall * size, 0), Vector3(1, 0.62, 1) * ([0.040, 0.052, 0.044, 0.026][i] if id != "grass_tree" else 0.022) * size * thin, petal.lightened(0.10 * i if id != "ginger" else 0.05 * i), 8, 5)
			for s: float in [-1.0, 1.0]:
				_leaf(m, Vector3(0, long * 0.45, 0), Vector3(s * 0.6, 0.8, 0.2) * 0.13 * size, 0.026 * size, leaf, leaf.lightened(0.2))
		_:
			var out := 0.062 * size * thin
			for i in 7:  # An open face with a round middle.
				var a := i * TAU / 7.0
				m.xf = from * Transform3D(turn, at) * Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.45 if not dried else 0.85), top)
				m.ball(Vector3(out * 0.72, 0, 0), Vector3(out * 0.62, out * 0.16, out * 0.40), petal if i % 2 else petal.lightened(0.07), 6, 4)
			m.xf = from * Transform3D(turn, at)
			m.ball(top + Vector3(0, 0.010, 0), Vector3(out * 0.40, out * 0.30, out * 0.40), Color("f3cf5a") if id not in ["sea_daisy", "paper_daisy"] else Color("c9803a"), 8, 5)
			_leaf(m, Vector3(0, long * 0.42, 0), Vector3(0.7, 0.7, 0.2) * 0.11 * size, 0.026 * size, leaf, leaf.lightened(0.2))
	m.xf = from


## A leaf that can be seen from both sides.
static func _leaf(m: MeshKit, at: Vector3, d: Vector3, wide: float, color: Color, tip: Color) -> void:
	var side := d.cross(Vector3.UP).normalized()
	if side.length() < 0.5:
		side = Vector3.RIGHT
	var face := side.cross(d).normalized()
	m.surf(4, 4, func(u: float, v: float) -> Vector3:
		var w := wide * 0.5 * sin(PI * pow(v, 0.75)) + 0.0015
		var a := u * TAU
		return at + d * v + side * cos(a) * w + face * (sin(a) * 0.004 - 0.12 * d.length() * v * v), func(_u: float, v: float, _p: Vector3) -> Color:
			return color.lerp(tip, v), true)


static var _bunches := {}


## Three of one kind tied with string, hanging head down from where it is tied.
static func bunch(id: String, dried: bool) -> ArrayMesh:
	var key := "%s %s" % [id, dried]
	if not _bunches.has(key):
		var m := MeshKit.new(hash(id) % 1000)
		for i in 4 if not Dried.is_fruit(id) else 0:
			var a := i * TAU / 4.0 + 0.5
			stem(m, id, Vector3(cos(a) * 0.006, 0.02, sin(a) * 0.006), Vector3(cos(a) * 0.20, -1.0, sin(a) * 0.20), 0.27 + 0.045 * (i % 3), dried, 1.0)
			m.stick(Vector3(0, 0, 0), Vector3(cos(a) * 0.022, 0.075, sin(a) * 0.022), 0.006, Color("7f8a4e") if not dried else Color("94805a"), 4)
		if Dried.is_fruit(id):
			DriedModels.string(m, id, dried)
		HomeKit.binding(m, Vector3(0, 0.005, 0), 0.019, 0.045, 2)
		_bunches[key] = m.mesh()
	return _bunches[key]


## One standing up, for a vase or a boot.
static func upright(id: String) -> ArrayMesh:
	var key := id + " up"
	if not _bunches.has(key):
		var m := MeshKit.new(hash(id) % 1000)
		stem(m, id, Vector3.ZERO, Vector3(0.06, 1, 0.10), 0.30, false, 1.5)
		stem(m, id, Vector3(0.01, 0, 0), Vector3(-0.35, 1, 0.05), 0.20, false, 1.1)
		_bunches[key] = m.mesh()
	return _bunches[key]


static func make_more() -> void:
	for id: String in Holds.STEMS:
		bunch(id, false)
		bunch(id, true)
		upright(id)
	for id: String in Dried.FRUITS:
		bunch(id, false)
		bunch(id, true)


## A picked thing standing on a table top, no larger than a bowl: its middle over the spot and its foot on the wood.
static func set_down(look: Look, node: Node3D, mesh: Mesh, at: Vector3, most := 0.40) -> MeshInstance3D:
	var box := mesh.get_aabb()
	var big := minf(1.0, most / maxf(maxf(box.size.x, box.size.z), box.size.y * 0.8))
	var part := look.put_mesh(mesh, node)
	part.scale = Vector3.ONE * big
	part.position = at - Vector3(box.get_center().x, box.position.y, box.get_center().z) * big
	return part


# --- What is on them ------------------------------------------------------------------------------------------------------


static func state(thing: Dictionary, sim: Sim) -> String:
	if thing.id not in ["drying_rack", Bunches.ID]:
		return ""
	return str(Holds.on(thing).map(func(each: Variant) -> bool: return each != null and Holds.is_dry(each, sim.state.last_seen_utc)))


static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	if thing.id == "plate_rack":
		for i in Shelf.shows(thing).size():
			stand_plate(look, node, FoodModels.keepsake(thing.shows[i]), SLOTS.plate_rack[i])
		return
	var on := Holds.on(thing)
	for i in on.size():
		if on[i] == null:
			continue
		var at: Vector3 = SLOTS[thing.id][i]
		if thing.id == "drying_rack":
			look.put_mesh(bunch(on[i].id, Holds.is_dry(on[i], sim.state.last_seen_utc)), node, at - Vector3(0, 0.09, 0)).rotation.y = i * 1.3
		elif thing.id == Bunches.ID:  # They meet at the top, where the ribbon is.
			look.put_mesh(bunch(on[i].id, Holds.is_dry(on[i], sim.state.last_seen_utc)), node, at).transform.basis = Basis(Vector3.BACK, at.x * 5.0) * Basis(Vector3.UP, i * 1.3) * Basis.from_scale(Vector3.ONE * 1.5)
		elif on[i].kind == "dish":
			look.put_mesh(FoodModels.bowl(on[i].id), node, at)
		elif on[i].id in Holds.STEMS:
			_glass(look, node, at)
			look.put_mesh(upright(on[i].id), node, at + Vector3(0, 0.05, 0))
		else:
			set_down(look, node, PlantModels.gift(on[i].id), at, 0.36)


static var _glass_mesh: ArrayMesh


static func _glass(look: Look, node: Node3D, at: Vector3) -> void:
	if _glass_mesh == null:
		var m := MeshKit.new(5)
		HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.055], [0.02, 0.075], [0.09, 0.080], [0.14, 0.055], [0.17, 0.062], [0.165, 0.050], [0.12, 0.045], [0.115, 0.0]], HomeKit.SEA, 14)
		_glass_mesh = m.mesh()
	look.put_mesh(_glass_mesh, node, at)


## Leaning back in the rack with its face to the front, whichever way it was drawn.
static func stand_plate(look: Look, node: Node3D, mesh: Mesh, at: Vector3) -> void:
	var box := mesh.get_aabb()
	var flat := box.size.y < minf(box.size.x, box.size.z) * 0.6
	var tall := box.size.z if flat else box.size.y
	var big := 0.38 / maxf(tall, box.size.x)
	var turn := Basis(Vector3.RIGHT, (PI * 0.5 if flat else 0.0) - 0.22)
	var part := look.put_mesh(mesh, node)
	part.transform = Transform3D(turn.scaled(Vector3.ONE * big), at + Vector3(0, tall * 0.5 * big, 0) - turn * box.get_center() * big)


# --- The tea tray ---------------------------------------------------------------------------------------------------------


static func _tea_tray(m: MeshKit) -> void:
	m.part(1, "post")
	for x: float in [-0.30, 0.30]:
		for z: float in [-0.19, 0.19]:
			m.tube([Vector3(x * 1.10, 0.0, z * 1.12), Vector3(x * 1.04, 0.10, z * 1.04), Vector3(x, 0.21, z)], [0.032, 0.022, 0.034], HomeKit.DARK_WOOD, 6, 3)
	m.part(2, "lay")
	slab(m, Vector3(0, 0.225, 0), Vector3(0.88, 0.05, 0.62), grain(m, Color("b98a55")), 3.4, Vector3.ZERO, 22)
	var ring := []
	var thick := []
	for i in 23:  # A raised edge, higher at the ends where the hands go.
		var a := i * TAU / 22.0
		var k := pow(pow(absf(cos(a)), 3.4) + pow(absf(sin(a)), 3.4), -1.0 / 3.4)
		ring.append(Vector3(cos(a) * k * 0.42, 0.265 + 0.045 * pow(absf(cos(a)), 6.0), sin(a) * k * 0.29))
		thick.append(0.020)
	m.tube(ring, thick, HomeKit.DARK_WOOD.lightened(0.05), 5, 22)
	m.part(3, "hang")
	for i in 2:
		var at: Vector3 = CUPS[i]
		HomeKit.turned(m, at - Vector3(0, 0.018, 0), [[0.0, 0.0], [0.0, 0.05], [0.014, 0.085], [0.020, 0.080], [0.012, 0.0]], HomeKit.CREAM, 10)
		HomeKit.turned(m, at, [[0.0, 0.030], [0.02, 0.048], [0.075, 0.060], [0.10, 0.063], [0.10, 0.053], [0.075, 0.050], [0.072, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("9a6238") if v > 0.97 else (HomeKit.CREAM if v > 0.45 else HomeKit.CORAL), 12)
		m.tube([at + Vector3(0.05, 0.085, 0.01), at + Vector3(0.095, 0.075, 0.02), at + Vector3(0.09, 0.035, 0.02), at + Vector3(0.045, 0.028, 0.01)], [0.010, 0.011, 0.011, 0.010], HomeKit.CORAL, 5, 5)


## A round glazed pot with a cream band, a bent handle and a proper spout.
static func _tea_tray__pot(m: MeshKit) -> void:
	var at := Vector3(-0.15, 0.255, 0.0)
	m.part(1, "hang")
	HomeKit.turned(m, at, [[0.0, 0.0], [0.0, 0.075], [0.018, 0.105], [0.055, 0.142], [0.095, 0.152], [0.135, 0.140], [0.170, 0.108], [0.190, 0.078], [0.196, 0.0]], func(_u: float, _v: float, p: Vector3) -> Color:
		var y := p.y - at.y
		return HomeKit.CREAM if y > 0.080 and y < 0.120 else (HomeKit.CORAL.darkened(0.18) if y < 0.015 else HomeKit.CORAL), 16)
	HomeKit.turned(m, at + Vector3(0, 0.186, 0), [[0.0, 0.088], [0.012, 0.090], [0.034, 0.062], [0.045, 0.024], [0.048, 0.0]], HomeKit.CREAM, 12)
	m.ball(at + Vector3(0, 0.252, 0), Vector3(0.026, 0.022, 0.026), HomeKit.GOLD, 9, 6)
	m.tube([at + Vector3(0.11, 0.055, 0), at + Vector3(0.175, 0.085, 0), at + Vector3(0.195, 0.145, 0), at + Vector3(0.235, 0.195, 0)], [0.046, 0.034, 0.024, 0.021], HomeKit.CORAL, 8, 7)
	m.tube([at + Vector3(-0.115, 0.160, 0), at + Vector3(-0.205, 0.175, 0), at + Vector3(-0.235, 0.105, 0), at + Vector3(-0.190, 0.045, 0), at + Vector3(-0.125, 0.050, 0)], [0.018, 0.019, 0.019, 0.018, 0.018], HomeKit.CORAL, 6, 10)


## The stream from the spout to a cup, in the colour of the tea.
static func stream(from: Vector3, to: Vector3, color: Color) -> ArrayMesh:
	var m := MeshKit.new(3)
	m.tube([from, from.lerp(to, 0.35) + Vector3(0, 0.045, 0), from.lerp(to, 0.75) + Vector3(0, 0.0, 0), to], [0.012, 0.011, 0.010, 0.009], color, 6, 9)
	return m.mesh()


# --- The drying rack ------------------------------------------------------------------------------------------------------


## Two forked branches with a pole laid across, a string of pegs along it, and a flat basket below for what falls.
static func _drying_rack(m: MeshKit) -> void:
	var bark := HomeKit.WOOD
	for s: float in [-1.0, 1.0]:
		m.part(1 if s < 0.0 else 2, "post")
		m.tube([Vector3(s * 0.43, 0.0, 0.26), Vector3(s * 0.415, 0.50, 0.12), Vector3(s * 0.40, 0.98, 0.0), Vector3(s * 0.395, 1.32, -0.09)], [0.040, 0.034, 0.032, 0.022], m.vary(bark), 6, 7)
		m.tube([Vector3(s * 0.43, 0.0, -0.27), Vector3(s * 0.415, 0.52, -0.13), Vector3(s * 0.40, 1.00, 0.0), Vector3(s * 0.40, 1.36, 0.10)], [0.038, 0.033, 0.030, 0.020], m.vary(bark), 6, 7)
	m.part(3, "lay")
	m.tube([Vector3(-0.475, 1.255, 0.015), Vector3(-0.15, 1.275, 0.005), Vector3(0.18, 1.262, 0.02), Vector3(0.475, 1.285, 0.01)], [0.030, 0.034, 0.032, 0.026], HomeKit.DARK_WOOD, 8, 9)
	m.part(4, "rope")
	for s: float in [-1.0, 1.0]:
		HomeKit.binding(m, Vector3(s * 0.40, 1.24, 0.005), 0.052, 0.10, 3, HomeKit.CORAL)
	for at: Vector3 in SLOTS.drying_rack:  # A loop for each bundle, and a peg to keep it.
		m.tube([at + Vector3(-0.012, 0.095, 0.0), at + Vector3(-0.022, 0.02, 0.0), at + Vector3(0.0, -0.035, 0.0), at + Vector3(0.022, 0.02, 0.0), at + Vector3(0.012, 0.095, 0.0)], [0.007, 0.007, 0.007, 0.007, 0.007], HomeKit.ROPE, 4, 8)
		m.tube([at + Vector3(0.0, 0.015, 0.032), at + Vector3(0.0, 0.10, 0.036)], [0.014, 0.017], HomeKit.CORAL, 6, 1)
	m.part(5, "lay")
	for z: float in [-0.165, 0.165]:
		m.stick(Vector3(-0.44, 0.37, z), Vector3(0.44, 0.37, z), 0.018, HomeKit.DARK_WOOD)
	HomeKit.turned(m, Vector3(0, 0.36, 0), [[0.0, 0.0], [0.0, 0.18], [0.03, 0.235], [0.10, 0.265], [0.115, 0.250], [0.045, 0.215], [0.028, 0.0]], func(u: float, v: float, _p: Vector3) -> Color:
		return HomeKit.ROPE.darkened(0.26 * float((roundi(u * 20.0) + roundi(v * 6.0)) % 2)), 20)
	for i in 4:  # A few leaves have come down already.
		var a := i * 1.8 + 0.4
		_leaf(m, Vector3(cos(a) * 0.05, 0.40, sin(a) * 0.05), Vector3(cos(a) * 0.14, 0.02, sin(a) * 0.14), 0.05, Color("94905a"), Color("c0a86a"))


# --- The bunch hook -------------------------------------------------------------------------------------------------------


## A round of driftwood on the wall with a peg in it, and a ribbon on the peg.
static func _bunch_hook(m: MeshKit) -> void:
	m.part(1, "hang")
	m.ball(Vector3(0, 1.60, WALL + 0.012), Vector3(0.115, 0.115, 0.030), HomeKit.PALE_WOOD, 20, 7)
	m.ball(Vector3(0, 1.60, WALL + 0.030), Vector3(0.080, 0.080, 0.022), HomeKit.SEA, 18, 6)
	m.tube([Vector3(0, 1.595, WALL + 0.03), Vector3(0, 1.600, WALL + 0.12), Vector3(0, 1.640, WALL + 0.17)], [0.022, 0.020, 0.024], HomeKit.WOOD, 8, 4)
	m.part(2, "rope")
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(0, 1.605, WALL + 0.125), Vector3(s * 0.045, 1.55, WALL + 0.13), Vector3(s * 0.060, 1.50, WALL + 0.125)], [0.009, 0.009, 0.009], HomeKit.ROPE, 5, 4)
		m.tube([Vector3(0, 1.585, WALL + 0.145), Vector3(s * 0.060, 1.615, WALL + 0.16), Vector3(s * 0.095, 1.585, WALL + 0.16), Vector3(s * 0.050, 1.565, WALL + 0.16), Vector3(0, 1.585, WALL + 0.15)], [0.012, 0.015, 0.016, 0.015, 0.012], HomeKit.CORAL, 6, 8)
	m.ball(Vector3(0, 1.585, WALL + 0.158), 0.021, HomeKit.CORAL.lightened(0.1), 8, 6)


# --- The plate rack -------------------------------------------------------------------------------------------------------


static func _plate_rack(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:  # Two sides, each a board with a round head.
		m.part(1 if s < 0.0 else 2, "post")
		slab(m, Vector3(s * 0.435, 0.52, -0.015), Vector3(1.08, 0.055, 0.32), HomeKit.SEA, 3.0, Vector3(0, 0, PI * 0.5), 18)
		slab(m, Vector3(s * 0.435, 0.035, 0.0), Vector3(0.10, 0.07, 0.52), HomeKit.SEA.darkened(0.08), 4.0, Vector3.ZERO, 14)
	for row in 2:
		m.part(3 + row, "lay")
		var at: Vector3 = SLOTS.plate_rack[row * 2]
		var y := at.y - 0.03
		slab(m, Vector3(0, y, at.z + 0.01), Vector3(0.86, 0.045, 0.22), grain(m, HomeKit.PALE_WOOD), 6.0, Vector3.ZERO, 16)
		m.tube([Vector3(-0.42, y + 0.065, at.z + 0.105), Vector3(0.42, y + 0.065, at.z + 0.105)], [0.018, 0.018], HomeKit.BRASS, 7, 1)
		m.tube([Vector3(-0.42, y + 0.32, at.z - 0.115), Vector3(0.42, y + 0.32, at.z - 0.115)], [0.018, 0.018], HomeKit.DARK_WOOD, 7, 1)
		for i in 9:
			var x := -0.36 + i * 0.09
			m.tube([Vector3(x, y, at.z - 0.075), Vector3(x, y + 0.32, at.z - 0.115)], [0.011, 0.011], HomeKit.PALE_WOOD, 4, 1)
	m.part(5, "hang")
	m.tube([Vector3(-0.42, 1.02, -0.05), Vector3(0, 1.075, -0.05), Vector3(0.42, 1.02, -0.05)], [0.030, 0.046, 0.030], HomeKit.SEA, 8, 8)
	for i in 5:  # A cut-out flower, painted on.
		var a := i * TAU / 5.0
		m.ball(Vector3(cos(a) * 0.026, 1.075 + sin(a) * 0.026, -0.008), Vector3(0.017, 0.017, 0.008), HomeKit.CREAM, 6, 4)
	m.ball(Vector3(0, 1.075, -0.002), 0.012, HomeKit.GOLD, 6, 4)


# --- The counter ----------------------------------------------------------------------------------------------------------


static func _kitchen_counter(m: MeshKit) -> void:
	var top := Color("cfa56c")
	m.part(1, "post")
	for x: float in [-0.86, 0.02, 0.86]:
		for z: float in [-0.30, 0.30]:
			m.tube([Vector3(x, 0.0, z), Vector3(x, 0.36, z), Vector3(x, 0.72, z)], [0.050, 0.040, 0.050], HomeKit.DARK_WOOD, 8, 4)
	m.part(2, "lay")
	slab(m, Vector3(0, 0.17, 0), Vector3(1.74, 0.045, 0.64), grain(m, HomeKit.WOOD), 8.0, Vector3.ZERO, 20)
	m.part(3, "lay")
	slab(m, Vector3(0, 0.755, 0), Vector3(1.94, 0.085, 0.86), grain(m, top), 7.0, Vector3.ZERO, 32)
	slab(m, Vector3(0, 0.86, -0.395), Vector3(1.90, 0.15, 0.045), Color("e9dcc0"), 8.0, Vector3.ZERO, 16)
	for i in 6:  # Tiles along the back.
		slab(m, Vector3(-0.78 + i * 0.312, 0.875, -0.368), Vector3(0.25, 0.10, 0.012), HomeKit.SEA if i % 2 else HomeKit.SEA.lightened(0.35), 6.0, Vector3.ZERO, 8)
	m.part(4, "set")  # The sink, a glazed bowl let into the top.
	var at := Vector3(-0.56, 0.0, 0.03)
	HomeKit.turned(m, at, [[0.56, 0.0], [0.57, 0.16], [0.66, 0.26], [0.795, 0.295], [0.835, 0.305], [0.838, 0.275], [0.815, 0.258], [0.805, 0.0]], func(_u: float, v: float, p: Vector3) -> Color:
		if v > 0.95:
			return Color("7fc4cf")
		return Color("5fb0bd").lerp(Color("e6f3ee"), 0.35 * float(Vector2(p.x - at.x, p.z - at.z).length() < 0.2)) if v > 0.84 else Color("f3ead6"), 24)
	m.tube([Vector3(-0.56, 0.78, -0.31), Vector3(-0.56, 1.03, -0.31), Vector3(-0.56, 1.13, -0.24), Vector3(-0.56, 1.11, -0.13), Vector3(-0.56, 1.03, -0.10)], [0.030, 0.026, 0.026, 0.025, 0.028], HomeKit.BRASS, 8, 14)
	m.tube([Vector3(-0.56, 1.00, -0.33), Vector3(-0.46, 1.12, -0.33), Vector3(-0.36, 1.19, -0.32)], [0.014, 0.014, 0.014], HomeKit.IRON, 6, 4)
	m.ball(Vector3(-0.35, 1.20, -0.32), 0.030, HomeKit.CORAL, 8, 6)
	m.part(5, "drape")  # A curtain on the left, gathered, and open shelves on the right.
	m.tube([Vector3(-0.86, 0.68, 0.355), Vector3(0.02, 0.68, 0.355)], [0.012, 0.012], HomeKit.BRASS, 6, 1)
	for back in 2:
		m.surf(30, 4, func(u: float, v: float) -> Vector3:
			var x := lerpf(-0.85, 0.0, u if back == 0 else 1.0 - u)
			return Vector3(x, lerpf(0.69, 0.06, v), 0.355 - 0.008 * back + (0.012 + 0.020 * v) * sin((x + 0.85) * 52.0)), func(_u: float, v: float, p: Vector3) -> Color:
				return HomeKit.CREAM if v > 0.80 and v < 0.99 else HomeKit.CORAL.darkened(0.12 * (0.5 - 0.5 * sin((p.x + 0.85) * 52.0))), false, false)
	m.part(6, "hang")
	HomeKit.turned(m, Vector3(0.30, 0.19, 0.06), [[0.0, 0.0], [0.0, 0.10], [0.04, 0.145], [0.17, 0.155], [0.25, 0.115], [0.27, 0.125], [0.27, 0.0]], HomeKit.CLAY, 14)
	m.ball(Vector3(0.30, 0.475, 0.06), Vector3(0.10, 0.022, 0.10), HomeKit.PALE_WOOD, 12, 5)
	HomeKit.turned(m, Vector3(0.66, 0.19, 0.04), [[0.0, 0.0], [0.0, 0.11], [0.03, 0.155], [0.13, 0.175], [0.14, 0.160], [0.10, 0.15], [0.10, 0.0]], func(u: float, v: float, _p: Vector3) -> Color:
		return HomeKit.ROPE.darkened(0.24 * float((roundi(u * 16.0) + roundi(v * 6.0)) % 2)), 16)
	for i in 5:
		var a := i * TAU / 4.0
		m.ball(Vector3(0.66 + (cos(a) * 0.075 if i < 4 else 0.0), 0.325 + 0.045 * float(i == 4), 0.04 + (sin(a) * 0.075 if i < 4 else 0.0)), Vector3(0.062, 0.052, 0.062), Color("c9824a") if i % 2 else Color("e0a94e"), 8, 6)


# --- The pantry -----------------------------------------------------------------------------------------------------------


## A dresser that steps back as it goes up, so that every shelf can be seen from above.
static func _pantry(m: MeshKit) -> void:
	var wood := Color("c99a62")
	for s: float in [-1.0, 1.0]:
		m.part(1 if s < 0.0 else 2, "post")
		m.surf(10, 9, func(u: float, v: float) -> Vector3:  # A side that curves back, thick enough to stand by itself.
			var y := 1.50 * v
			var front := lerpf(0.36, 0.10, smoothstep(0.12, 0.85, v)) - 0.03 * float(v > 0.95)
			var a := u * TAU
			var k := pow(pow(absf(cos(a)), 6.0) + pow(absf(sin(a)), 6.0), -1.0 / 6.0)
			var mid := (front - 0.36) * 0.5
			return Vector3(s * 0.435 + cos(a) * k * 0.028, y, mid + sin(a) * k * (front + 0.36) * 0.5), m.vary(wood, 0.03), true)
		m.ball(Vector3(s * 0.435, 1.53, -0.13), Vector3(0.050, 0.050, 0.050), HomeKit.SEA, 9, 6)
	m.part(3, "lay")
	for i in 5:  # Painted boards behind.
		slab(m, Vector3(-0.33 + i * 0.165, 0.78, -0.345), Vector3(1.42, 0.03, 0.155), m.vary(HomeKit.SEA, 0.025), 8.0, Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT).get_euler(), 8)
	m.part(4, "lay")
	for row in 3:
		var at: Vector3 = SLOTS.pantry[row * 2]
		var deep: float = [0.40, 0.52, 0.64][row]
		slab(m, Vector3(0, at.y - 0.022, -0.35 + deep * 0.5), Vector3(0.86, 0.045, deep), grain(m, wood.lightened(0.08)), 8.0, Vector3.ZERO, 16)
		m.tube([Vector3(-0.42, at.y + 0.028, -0.345 + deep), Vector3(0.42, at.y + 0.028, -0.345 + deep)], [0.013, 0.013], HomeKit.SEA, 6, 1)
	m.part(5, "lay")  # A carved top, with somebody's crab cut into it.
	m.surf(20, 5, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 0.92
		var a := v * TAU
		var tall := 0.055 + 0.055 * pow(cos(x * 3.3), 2.0)
		return Vector3(x, 1.50 + tall * 0.55 + sin(a) * tall, -0.12 + cos(a) * 0.030), HomeKit.SEA)
	m.ball(Vector3(0, 1.555, -0.082), Vector3(0.042, 0.028, 0.014), HomeKit.CREAM, 9, 5)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.055, 1.585, -0.082), Vector3(0.017, 0.017, 0.010), HomeKit.CREAM, 7, 4)
		m.stick(Vector3(s * 0.03, 1.555, -0.080), Vector3(s * 0.055, 1.58, -0.080), 0.006, HomeKit.CREAM, 4)


# --- The bread oven -------------------------------------------------------------------------------------------------------


static func _bread_oven(m: MeshKit) -> void:
	_oven(m, true)


static func _bread_oven_off(m: MeshKit) -> void:
	_oven(m, false)


## A clay dome on a stone foot, with a chimney, wood stacked beside it and a ledge for what comes out.
static func _oven(m: MeshKit, lit: bool) -> void:
	var clay := Color("dd8a5c")
	var c := Vector3(-0.42, 0, -0.02)
	m.part(1, "set")
	for row in 3:  # Round field stones, with the joints between them.
		var n := 9
		for i in n:
			var a := (i + 0.5 * (row % 2)) * TAU / n
			m.ball(c + Vector3(cos(a) * 0.405, 0.085 + row * 0.155, sin(a) * 0.375), Vector3(0.158, 0.092, 0.120), m.vary(HomeKit.STONE if (i + row) % 3 else HomeKit.DARK_STONE.lightened(0.1), 0.05), 7, 4, 0.04)
	m.part(2, "lay")
	slab(m, c + Vector3(0, 0.505, 0.01), Vector3(1.04, 0.075, 0.96), Color("cbbfa8"), 2.6, Vector3.ZERO, 22)
	m.part(3, "shape")
	m.surf(20, 8, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var b := v * PI * 0.5
		var r := pow(cos(b), 0.62)
		return c + Vector3(cos(a) * r * 0.455, 0.53 + 0.62 * sin(b), sin(a) * r * 0.415 - 0.01), func(u: float, v: float, p: Vector3) -> Color:
			var soot := smoothstep(0.24, 0.05, Vector2(p.x - MOUTH.x, (p.y - 0.99) * 0.8).length()) * float(p.z > 0.1)
			return clay.lightened(0.05 * sin(u * 25.0 + v * 9.0)).lerp(Color("5a4640"), 0.55 * soot), true)
	m.part(4, "set")  # The mouth: a dark arch with a rim, and the fire inside.
	var arch := func(a: float, r: float) -> Vector2:
		return Vector2(cos(a) * 0.175 * r, 0.02 + (0.255 * sin(a) if sin(a) > 0.0 else 0.0) * r)
	m.glow = 0.75 if lit else 0.0
	m.surf(18, 3, func(u: float, v: float) -> Vector3:
		var p: Vector2 = arch.call(u * PI, 1.0 - v)
		return Vector3(MOUTH.x + p.x, 0.55 + p.y, MOUTH.z + 0.012 - 0.02 * v), func(_u: float, v: float, p: Vector3) -> Color:
			if not lit:
				return Color("3b2d2c").lerp(Color("241c1f"), v)
			return Color("ffcf6a").lerp(Color("e0592b"), smoothstep(0.57, 0.80, p.y)), false, false)
	m.glow = 0.0
	var rim := []
	for i in 15:
		var a := -0.12 + i * (PI + 0.24) / 14.0
		rim.append(Vector3(MOUTH.x + cos(a) * 0.205, 0.56 + maxf(-0.02, sin(a) * 0.295), MOUTH.z + 0.012))
	m.tube(rim, rim.map(func(_p: Vector3) -> float: return 0.045), Color("b8654a"), 6, 14)
	for i in 3:
		var x := MOUTH.x + (i - 1) * 0.085
		if lit:
			m.glow = 1.0
			m.ball(Vector3(x, 0.60 + 0.015 * (i % 2), MOUTH.z + 0.030), Vector3(0.026, 0.055 + 0.03 * float(i == 1), 0.018), Color("fff0b8") if i == 1 else Color("ffb84a"), 7, 5)
			m.glow = 0.0
		m.stick(Vector3(x - 0.05, 0.565, MOUTH.z + 0.045), Vector3(x + 0.05, 0.575, MOUTH.z + 0.030), 0.018, Color("6a4a3c"), 6)
	m.part(5, "set")
	m.tube([Vector3(CHIMNEY.x, 0.95, CHIMNEY.z), Vector3(CHIMNEY.x, 1.30, CHIMNEY.z), Vector3(CHIMNEY.x, 1.52, CHIMNEY.z)], [0.125, 0.095, 0.090], clay.darkened(0.06), 11, 3)
	HomeKit.turned(m, Vector3(CHIMNEY.x, 1.50, CHIMNEY.z), [[0.0, 0.09], [0.02, 0.125], [0.09, 0.125], [0.11, 0.105], [0.10, 0.07], [0.02, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
		return Color("3f3335") if v > 0.78 else Color("b8654a"), 14)
	m.part(6, "set")  # Beside it, a ledge.
	for x: float in [0.28, 0.80]:
		for y in 2:
			for z: float in [-0.20, 0.10]:
				m.ball(Vector3(x, 0.10 + y * 0.18, z), Vector3(0.10, 0.105, 0.165), m.vary(HomeKit.STONE, 0.05), 7, 4, 0.05)
	slab(m, Vector3(0.535, 0.425, -0.03), Vector3(0.80, 0.07, 0.62), Color("cbbfa8"), 5.0, Vector3.ZERO, 20)
	m.part(7, "lay")
	for p: Vector2 in [Vector2(0.44, 0.06), Vector2(0.54, 0.06), Vector2(0.64, 0.06), Vector2(0.49, 0.145), Vector2(0.59, 0.145), Vector2(0.54, 0.23)]:
		m.tube([Vector3(p.x, p.y, -0.27), Vector3(p.x, p.y, 0.22)], [0.045, 0.045], func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("e0c79c") if v < 0.05 or v > 0.95 else HomeKit.DARK_WOOD, 6, 1)
	m.part(8, "hang")
	slab(m, Vector3(0.44, 0.475, -0.03), Vector3(0.34, 0.025, 0.42), grain(m, HomeKit.WOOD), 5.0, Vector3(0, 0.2, 0), 16)
	m.surf(16, 9, func(u: float, v: float) -> Vector3:  # A loaf, cut across the top.
		var a := u * TAU
		var end := pow(sin(PI * clampf(v, 0.0, 1.0)), 0.45)
		return Vector3(0.44 + cos(a) * 0.092 * end, 0.545 + sin(a) * (0.075 if sin(a) > 0.0 else 0.055) * end, -0.03 + (v - 0.5) * 0.31), func(_u: float, v: float, p: Vector3) -> Color:
			return Color("f0d9a0") if p.y > 0.592 and absf(fposmod(v * 4.0, 1.0) - 0.5) < 0.17 else Color("c98a45"), true)
	HomeKit.turned(m, Vector3(0.75, 0.46, 0.04), [[0.0, 0.0], [0.0, 0.06], [0.03, 0.095], [0.09, 0.105], [0.10, 0.095], [0.07, 0.085], [0.065, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
		return Color("f6efda") if v > 0.85 else HomeKit.SEA, 14)
	m.tube([Vector3(0.90, 0.04, 0.26), Vector3(0.86, 0.75, 0.02), Vector3(0.845, 1.02, -0.07)], [0.018, 0.018, 0.018], HomeKit.PALE_WOOD, 6, 3)  # The peel.
	slab(m, Vector3(0.835, 1.17, -0.12), Vector3(0.24, 0.028, 0.34), grain(m, HomeKit.PALE_WOOD, false), 3.0, Vector3(1.22, 0, 0.05), 16)
