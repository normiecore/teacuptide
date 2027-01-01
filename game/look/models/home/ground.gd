extends RefCounted
## Floors, fences and things that lie on the ground. See FurnitureModels for what these constants mean, and Joins for the
## pieces that run on into their neighbours.

const HEIGHT := {"small_round_rug": 0.05, "large_round_rug": 0.05, "short_mat": 0.05, "longest_mat": 0.05, "picket_fence": 0.80, "hedge": 0.72, "gate": 0.95, "deck": 0.055, "mosaic": 0.05, "checker_tile": 0.055, "sand_garden": 0.42,
	"round_rug": 0.05, "long_mat": 0.05, "picnic_blanket": 0.36, "bunting": 2.30,
	"boards": 0.06, "grass_seed": 0.30, "lawn": 0.12, "ground_boards": 0.02, "ground_sand": 0.03, "ground_stone": 0.02, "ground_moss": 0.07, "ground_soil": 0.03, "ground_water": 0.06, "log_edging": 0.13, "pebble_edging": 0.13}
const FLOOR := Vector3(0, -0.23, 0)  ## Sitting on something flat, from the middle of a tile.
const SEATS := {"small_round_rug": [[FLOOR, 0.0, "floor"]], "large_round_rug": [[FLOOR, 0.0, "floor"]], "short_mat": [[FLOOR, 0.0, "floor"]], "longest_mat": [[FLOOR, 0.0, "floor"]], "round_rug": [[FLOOR, 0.0, "floor"]], "long_mat": [[FLOOR, 0.0, "floor"]], "picnic_blanket": [[FLOOR, 0.0, "floor"]]}
const UNDER := {"small_round_rug": [0.56, 0.56, 0.45], "large_round_rug": [1.70, 1.70, 0.45], "short_mat": [1.12, 0.56, 0.42], "longest_mat": [2.18, 0.56, 0.42], "picket_fence": [0.60, 0.20, 0.70], "hedge": [0.62, 0.42, 0.82], "gate": [[-0.44, 0, 0.17, 0.17, 0.75], [0.44, 0, 0.17, 0.17, 0.75], [0, 0, 0.5, 0.14, 0.35]],
	"deck": [0.62, 0.62, 0.45], "mosaic": [0.62, 0.62, 0.35], "checker_tile": [0.62, 0.62, 0.35], "sand_garden": [1.18, 1.18, 0.75], "round_rug": [1.16, 1.16, 0.45],
	"long_mat": [1.65, 0.56, 0.42], "picnic_blanket": [1.12, 1.12, 0.40], "bunting": [[-1.38, 0, 0.28, 0.28, 0.75], [1.38, 0, 0.28, 0.28, 0.75]],
	"boards": [], "lawn": [], "ground_boards": [], "ground_sand": [], "ground_stone": [], "ground_moss": [], "ground_soil": [], "ground_water": [], "log_edging": [[0, -0.5, 0.52, 0.12, 0.55]], "pebble_edging": [[0, -0.5, 0.52, 0.12, 0.5]]}
const TOUCH := {"gate": [Vector3(0, 0.45, 0), Vector3(-0.35, 0.5, 0), Vector3(0.35, 0.5, 0)],
	"sand_garden": [Vector3(0, 0.08, 0), Vector3(-0.6, 0.1, -0.6), Vector3(0.6, 0.1, -0.6), Vector3(-0.6, 0.1, 0.6), Vector3(0.6, 0.1, 0.6)],
	"bunting": [Vector3(0, 1.80, 0), Vector3(-0.75, 1.85, 0), Vector3(0.75, 1.85, 0), Vector3(-1.38, 1.1, 0), Vector3(1.38, 1.1, 0)],
	"log_edging": [Vector3(0, 0.06, -0.5), Vector3(-0.3, 0.06, -0.5), Vector3(0.3, 0.06, -0.5)], "pebble_edging": [Vector3(0, 0.06, -0.5), Vector3(-0.3, 0.06, -0.5), Vector3(0.3, 0.06, -0.5)]}
const TILE := Color("4f93a3")
const RUG := Color("c95f4a")
const PAINT := {"small_round_rug": RUG, "large_round_rug": RUG, "short_mat": HomeKit.SEA, "longest_mat": HomeKit.SEA, "picket_fence": Joins.WHITE, "gate": HomeKit.SEA, "mosaic": HomeKit.CORAL, "checker_tile": TILE, "round_rug": RUG, "long_mat": HomeKit.SEA,
	"picnic_blanket": HomeKit.CORAL, "bunting": HomeKit.CORAL}
const MOVES := {"gate": {"left": Vector3(-0.40, 0, 0), "right": Vector3(0.40, 0, 0)}, "sand_garden": {"rake": Vector3(0.86, 0.17, 0)}, "bunting": {"flags": Vector3(0, 2.12, 0)}}
const MATTER := {"small_round_rug": "cloth", "large_round_rug": "cloth", "short_mat": "cloth", "longest_mat": "cloth", "picket_fence": "wood", "hedge": "earth", "gate": "wood", "deck": "wood", "mosaic": "stone", "checker_tile": "stone", "sand_garden": "stone",
	"round_rug": "cloth", "long_mat": "cloth", "picnic_blanket": "cloth", "bunting": "wood",
	"boards": "wood", "grass_seed": "earth", "lawn": "earth", "ground_boards": "wood", "ground_sand": "earth", "ground_stone": "stone", "ground_moss": "earth", "ground_soil": "earth", "ground_water": "stone", "log_edging": "wood", "pebble_edging": "stone"}
const WATER := {"ground_water": 0.02}  ## Where its surface is.
const PATTERNS := ["", "rings", "spiral", "scales"]  ## What the sand can be raked into. The first is waves.
const ROCKS := [[Vector3(-0.36, 0, -0.30), 0.20, 0.30], [Vector3(0.38, 0, -0.12), 0.15, 0.17], [Vector3(-0.08, 0, 0.42), 0.13, 0.12]]  ## Where, how wide, how tall.
const DISHES := [Vector3(0.10, 0.045, 0.05), Vector3(-0.22, 0.045, 0.02), Vector3(-0.02, 0.045, -0.26)]  ## Where bowls stand on the blanket.
static var there := []  ## What Sim.standing() said, while a whole home is gone through.
const GRID := Color("efe4cd")


## Which sides of a square of ground are its edge, and whether its grass is new. A pond has a bank where it ends.
static func state(thing: Dictionary, sim: Sim) -> String:
	if thing.id == Groundwork.WATER:
		return str(banks(thing, sim))
	if Groundwork.is_surface(thing.id):
		return "under" if _is_under(thing, sim) else ""
	if thing.id not in [Land.BOARDS, Land.LAWN]:
		return ""
	if Slope.is_ground(sim, thing):
		return "ground"
	return "%s %s %s" % [Land.edges(sim, Sim.tile_of(thing)), Land.walls(sim, Sim.tile_of(thing)), thing.id == Land.LAWN and Land.is_thin(thing, sim.state.last_seen_utc)]


static func banks(thing: Dictionary, sim: Sim) -> Array:
	var tile := Sim.tile_of(thing)
	return range(4).filter(func(i: int) -> bool: return not Groundwork.is_wet(sim, tile + Land.WAYS[i]) or sim.terrace_of(tile + Land.WAYS[i]) != sim.terrace_of(tile))


## Whether something stands or grows on this ground, so that little of it is seen.
static func _is_under(thing: Dictionary, sim: Sim) -> bool:
	return thing.id != Groundwork.WATER and (there[0].has(Sim.tile_of(thing)) if not there.is_empty() else not sim.is_bare(Sim.tile_of(thing)))


static func drawn(thing: Dictionary, sim: Sim) -> String:
	if Groundwork.is_surface(thing.id) and _is_under(thing, sim):
		return thing.id + "~under"
	if Slope.is_ground(sim, thing):
		return "lawn~ground"
	if thing.id == Land.LAWN and (there[1].has(Sim.tile_of(thing)) if not there.is_empty() else not sim.item_at(Sim.tile_of(thing), true).is_empty()) or thing.id == Land.LAWN and House.is_room(sim, Sim.tile_of(thing)):  # Nothing comes up through a rug, or a floor.
		return "lawn~flat"
	if thing.id == Land.LAWN and Land.is_thin(thing, sim.state.last_seen_utc):
		return "lawn~new"
	var how: String = PATTERNS[int(HomeSet.own(thing, "sand", 0)) % PATTERNS.size()] if thing.id == "sand_garden" else ""
	return Linen.drawn(sim, thing, thing.id + ("~" + how if how != "" else ""))


## What the bowls on a blanket are, and which way a gate stands open.
static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	if Slope.is_ground(sim, thing):
		return
	if thing.id in [Land.BOARDS, Land.LAWN]:
		var lawn: bool = thing.id == Land.LAWN
		var bed := Vector3(0, SOD if lawn else 0.0, 0)
		var thin := lawn and Land.is_thin(thing, sim.state.last_seen_utc)
		if thin:  # Seen while the grass goes down, and never again.
			look.put_mesh(ObjectModels.get_mesh(Land.BOARDS), node, bed).set_meta("bed", true)
		var open := Land.edges(sim, Sim.tile_of(thing))
		var walls := Land.walls(sim, Sim.tile_of(thing))
		for side: int in open:
			var parts := {}
			if thin or not lawn:
				parts["boards~edge"] = bed
			if lawn:
				parts[hem(posmod(side - 1, 4) in open, (side + 1) % 4 in open)] = Vector3.ZERO
			for part: String in parts:
				var edge := look.put_mesh(upright(part, side in walls, posmod(side - 1, 4) in walls, (side + 1) % 4 in walls), node, parts[part])
				edge.rotation.y = -side * PI * 0.5
				if part == "boards~edge":
					edge.set_meta("bed", lawn)
	elif thing.id == Groundwork.WATER:
		var tile := Sim.tile_of(thing)
		for side: int in banks(thing, sim):
			look.put_mesh(ObjectModels.get_mesh("ground_water~bank"), node, Vector3.ZERO, false).rotation.y = -side * PI * 0.5
		if posmod(tile.x * 5 + tile.y * 3, 7) in [0, 3]:
			look.put_mesh(ObjectModels.get_mesh("ground_water~lily"), node, Vector3.ZERO, false).rotation.y = tile.x * 1.3 + tile.y
	elif thing.id == "gate":
		swing(node, float(HomeSet.own(thing, "open", 0)))
	elif thing.id == "picnic_blanket":
		var on: Array = HomeSet.own(thing, "dishes", [])
		for i in mini(on.size(), DISHES.size()):
			look.put_mesh(FoodModels.bowl(on[i]), node, DISHES[i])


static var _upright := {}


## The side of a square, and where there is ground further down beyond it, one that doesn't bulge over that: somebody may have
## furniture against it. `left` and `right` are for the corners, which it goes half way round.
static func upright(part: String, here: bool, left: bool, right: bool) -> Mesh:
	var mesh := ObjectModels.get_mesh(part)
	if not (here or left or right):
		return mesh
	var which := [part, here, left, right]
	if not _upright.has(which):
		_upright[which] = Better.moved(mesh, func(at: PackedVector3Array, _colors: PackedColorArray) -> void:
			for i in at.size():
				at[i] = Vector3(clampf(at[i].x, -0.5 if left else -INF, 0.5 if right else INF), at[i].y, maxf(at[i].z, -0.5) if here else at[i].z))
	return _upright[which]


## 0 is shut, and 1 and -1 are open to either side.
static func swing(gate: Node3D, k: float) -> void:
	gate.get_node("left").rotation.y = -1.45 * k
	gate.get_node("right").rotation.y = 1.45 * k


static func make_more() -> void:
	Joins.make_all()
	for part: String in ["boards~edge", "lawn~edge", "lawn~edge_left", "lawn~edge_right", "lawn~edge_both", "lawn~new", "lawn~flat", "lawn~ground", "ground_water~bank", "ground_water~lily", "ground_boards~under", "ground_sand~under", "ground_stone~under", "ground_moss~under", "ground_soil~under"]:
		ObjectModels.get_mesh(part)
	for how: String in PATTERNS.slice(1):
		ObjectModels.get_mesh("sand_garden~" + how)


# --- Fences -------------------------------------------------------------------------------------------------------------


static func _picket_fence(m: MeshKit) -> void:
	Joins._draw_picket_fence(m, "alone")


static func _hedge(m: MeshKit) -> void:
	Joins._draw_hedge(m, "alone")


## Two posts. The two halves of the gate hang between them.
static func _gate(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.part(1 if s < 0.0 else 2, "post")
		m.tube([Vector3(s * 0.445, 0, 0), Vector3(s * 0.445, 0.84, 0)], [0.052, 0.046], HomeKit.PALE_WOOD, 9, 1)
		m.ball(Vector3(s * 0.445, 0.875, 0), Vector3(0.058, 0.064, 0.058), HomeKit.PALE_WOOD.lightened(0.10), 11, 7)
		HomeKit.binding(m, Vector3(s * 0.445, 0.22, 0), 0.053, 0.05, 2)
		HomeKit.binding(m, Vector3(s * 0.445, 0.60, 0), 0.051, 0.05, 2)


static func _gate__left(m: MeshKit) -> void:
	_leaf(m, -1.0)


static func _gate__right(m: MeshKit) -> void:
	_leaf(m, 1.0)


## Half a gate: rounded slats that climb towards the post, two rails and a brace.
static func _leaf(m: MeshKit, s: float) -> void:
	m.part(1, "hang")
	for y: float in [0.22, 0.56]:
		m.box(Vector3(s * 0.205, y, 0), Vector3(0.37, 0.065, 0.032), HomeKit.SEA.darkened(0.08), Vector3.ZERO, 0.0)
	HomeKit.plank(m, Vector3(s * 0.36, 0.24, 0), Vector3(s * 0.05, 0.54, 0), 0.030, 0.05, HomeKit.SEA.darkened(0.08))
	for i in 4:
		var x := 0.055 + i * 0.098
		Joins.picket(m, Vector3(s * x, 0.05, 0), 0.62 + 0.14 * sin((x + 0.02) / 0.40 * PI * 0.5) - 0.02, Vector3(1, 0, 0), HomeKit.SEA, 0.043)
	if s > 0.0:
		for z: float in [-0.036, 0.036]:  # A knob on either side.
			m.ball(Vector3(0.055, 0.42, z), 0.030, HomeKit.BRASS, 9, 6)


# --- Floors -------------------------------------------------------------------------------------------------------------


## Five planks from edge to edge, so that one tile runs straight on into the next.
static func _deck(m: MeshKit) -> void:
	var tones := [Color("b9925f"), Color("c49d6c"), Color("ad8757"), Color("bf9664"), Color("b48d5e")]
	for i in 5:
		m.part(1 + i, "lay")
		var z := -0.4 + i * 0.2
		var cut: float = [2.0, 0.18, 2.0, -0.22, 2.0][i]  # Some are in two lengths.
		for span: Vector2 in [Vector2(-0.5, 0.5)] if cut > 1.0 else [Vector2(-0.5, cut - 0.006), Vector2(cut + 0.006, 0.5)]:
			_board(m, span, z, m.vary(tones[i], 0.03))
			for x: float in [span.x + 0.055, span.y - 0.055]:
				for dz: float in [-0.05, 0.05]:
					m.ball(Vector3(x, 0.053, z + dz), Vector3(0.011, 0.004, 0.011), HomeKit.IRON.lightened(0.1), 5, 3)
	m.box(Vector3(0, 0.012, 0), Vector3(1.0, 0.02, 1.0), HomeKit.DARK_WOOD.darkened(0.35), Vector3.ZERO, 0.0)


## A plank with rounded long edges and a little grain.
static func _board(m: MeshKit, span: Vector2, z: float, color: Color) -> void:
	var o := m.rng.randf() * 9.0
	m.surf(maxi(2, roundi((span.y - span.x) * 9.0)), 6, func(u: float, v: float) -> Vector3:
		var i := roundi(v * 6.0)
		return Vector3(lerpf(span.x, span.y, u), [0.0, 0.040, 0.052, 0.054, 0.052, 0.040, 0.0][i], z + [-0.095, -0.095, -0.080, 0.0, 0.080, 0.095, 0.095][i]),
		func(u: float, v: float, _p: Vector3) -> Color:
			return color.darkened(0.10 * maxf(0.0, sin(u * (span.y - span.x) * 7.0 + v * 5.0 + o)) + (0.12 if v < 0.2 or v > 0.8 else 0.0)), false, false)


## One small glazed chip: four corners in the plane, a bevel, and a flat top.
static func _chip(m: MeshKit, corners: Array, color: Color, high := 0.048, gap := 0.008) -> void:
	var middle := Vector2.ZERO
	for c: Vector2 in corners:
		middle += c / corners.size()
	var foot := []
	var top := []
	for c: Vector2 in corners:
		var d := (c - middle)
		var out := d.length()
		foot.append(middle + d * maxf(0.2, 1.0 - gap / out))
		top.append(middle + d * maxf(0.1, 1.0 - (gap + 0.014) / out))
	var inside := Vector3(middle.x, 0, middle.y)
	var up := func(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)
	var n := corners.size()
	for i in n:
		m.quad(up.call(foot[i], high - 0.014), up.call(foot[(i + 1) % n], high - 0.014), up.call(top[(i + 1) % n], high), up.call(top[i], high), color.darkened(0.06), inside)
	m.quad(up.call(top[0], high), up.call(top[1], high), up.call(top[2], high), up.call(top[3], high), color, inside)


## Chips laid in rings round one corner. A band leaves by the middle of two sides, so four tiles turned the right way
## make a circle, and others make waves. The same colours stand either side of that middle, so any turn meets well.
static func _mosaic(m: MeshKit) -> void:
	m.part(1, "set")
	m.box(Vector3(0, 0.017, 0), Vector3(1.0, 0.034, 1.0), GRID.darkened(0.16), Vector3.ZERO, 0.0)
	var wide := 1.0 / 9.0
	for ring in 13:
		m.part(2 + mini(ring / 3, 3), "hang")
		var count := maxi(1, roundi((ring + 0.5) * wide * PI * 0.5 / 0.135))
		for i in count:
			var corners := []
			var clipped := true
			for c: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]:
				var a := (i + c.x) / count * PI * 0.5
				var p := Vector2(cos(a), sin(a)) * (ring + c.y) * wide
				if p.x < 0.995 and p.y < 0.995:
					clipped = false
				corners.append(Vector2(minf(p.x, 1.0), minf(p.y, 1.0)) - Vector2(0.5, 0.5))
			var size := absf((corners[2] - corners[0]).cross(corners[3] - corners[1])) * 0.5
			if clipped or size < 0.0022:
				continue
			var color := HomeKit.CORAL if ring in [3, 5] else HomeKit.CORAL.lightened(0.10) if ring == 4 else Color("e9b44c") if ring == 0 else Color("4f93a3") if ring >= 11 else GRID
			_chip(m, corners, m.vary(color, 0.025), 0.048, 0.007)


## Four glazed squares, light and dark by turns. The next tile carries on the pattern.
static func _checker_tile(m: MeshKit) -> void:
	m.part(1, "set")
	m.box(Vector3(0, 0.017, 0), Vector3(1.0, 0.034, 1.0), GRID.darkened(0.22), Vector3.ZERO, 0.0)
	for i in 4:
		m.part(2 + i, "set")
		var at := Vector2(-0.25 + 0.5 * (i % 2), -0.25 + 0.5 * (i / 2))
		var color := TILE if (i % 2 + i / 2) % 2 == 0 else Color("f3e9d4")
		var tone := m.vary(color, 0.02)
		m.surf(12, 5, func(u: float, v: float) -> Vector3:  # A shallow pillow, square with soft corners.
			var a := u * TAU + PI * 0.25
			var k := pow(pow(absf(cos(a)), 9.0) + pow(absf(sin(a)), 9.0), -1.0 / 9.0)
			var j := roundi(v * 5.0)
			var r: float = [0.241, 0.241, 0.225, 0.15, 0.07, 0.0][j] * k
			return Vector3(at.x + cos(a) * r, [0.02, 0.040, 0.050, 0.053, 0.054, 0.054][j], at.y + sin(a) * r),
			func(_u: float, v: float, _p: Vector3) -> Color: return tone.darkened(0.10 if v < 0.3 else 0.0), true)


# --- More garden --------------------------------------------------------------------------------------------------------

const SOD := -0.065  ## How far the boards lie below the top of the grass on them.
const HEM := [[0.0, 0.003], [0.075, -0.012], [0.13, -0.065], [0.145, -0.17], [0.125, -0.40], [0.09, -0.62], [0.03, -1.1], [-0.42, -2.55]]  ## How ground ends: how far out it has come, and how deep.
const FLAG_TONES := [Color("c9c1af"), Color("bdb5a3"), Color("d3cbb9"), Color("b6b0a2"), Color("c4b8a0")]
const FLAGS: Array[Rect2] = [Rect2(0.0, 0.0, 0.58, 0.36), Rect2(0.58, 0.0, 0.42, 0.66), Rect2(0.0, 0.36, 0.30, 0.64), Rect2(0.30, 0.36, 0.28, 0.30), Rect2(0.30, 0.66, 0.70, 0.34)]
const PLANKS := [Color("b9925f"), Color("c49d6c"), Color("ad8757"), Color("bf9664"), Color("b48d5e")]


## A square of planks on two beams. Its top is level with the lawn. See _boards_edge for what holds it up.
static func _boards(m: MeshKit) -> void:
	m.part(1, "lay")
	for x: float in [-0.32, 0.32]:
		m.box(Vector3(x, -0.105, 0), Vector3(0.09, 0.08, 0.99), HomeKit.DARK_WOOD, Vector3.ZERO, 0.0)
	for i in 5:
		if i in [1, 3]:
			m.part(1 + (i + 1) / 2, "lay")
		m.box(Vector3(0, -0.028, -0.4 + i * 0.2), Vector3(0.995, 0.062, 0.186), m.vary(PLANKS[i], 0.03), Vector3.ZERO, 0.004)


## On a side with nothing beyond it: a beam along the edge, and earth packed in under it down to the shell, like that under a terrace.
static func _boards_edge(m: MeshKit) -> void:
	m.box(Vector3(0, -0.105, -0.462), Vector3(1.0, 0.10, 0.07), HomeKit.DARK_WOOD.lightened(0.06), Vector3.ZERO, 0.004)
	m.stuff = "soil"
	m.surf(4, 5, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 1.06, -0.05 - 2.5 * v, -0.45 - 0.06 * sin(v * PI) - 0.05 * sin(u * TAU) * sin(v * PI) + 1.0 * v * v),
		func(_u: float, v: float, p: Vector3) -> Color: return Color("6b9450").lerp(Color("9a6f50"), smoothstep(0.02, 0.14, v)).lerp(Color("6a4a3c"), smoothstep(0.2, 1.0, v)).lightened(0.06 * sin(p.y * 14.0)), false, true)
	m.stuff = ""


## Four sods, laid edge to edge, and grass coming up between them.
static func _lawn(m: MeshKit) -> void:
	_sods(m, 5)


static func _lawn_new(m: MeshKit) -> void:
	_sods(m, 3)


static func _lawn_flat(m: MeshKit) -> void:
	_sods(m, 0)


## What is there to be touched and held while the garden's own ground is drawn over it (core/slope.gd).
static func _lawn_ground(m: MeshKit) -> void:
	m.stuff = "grass"
	m.surf(1, 1, func(u: float, v: float) -> Vector3: return Vector3(u - 0.5, -0.05, v - 0.5), HomeKit.TURF, false, false)
	m.stuff = ""


static func _sods(m: MeshKit, tufts: int) -> void:
	for i in 4:
		m.part(1 + i, "lay")
		var at := Vector3(-0.25 + 0.5 * (i % 2), 0, -0.25 + 0.5 * (i / 2))
		m.glow = -1.75
		m.stuff = "grass"
		m.ground = 0.003
		m.surf(2, 2, func(u: float, v: float) -> Vector3: return at + Vector3((u - 0.5) * 0.5, 0.003, (v - 0.5) * 0.5), HomeKit.TURF, false, false)
		m.stuff = ""
		m.ground = NAN
		m.glow = 0.0
	m.part(5, "hang")
	for i in tufts:
		var p := Vector3(m.rng.randf_range(-0.44, 0.44), 0, m.rng.randf_range(-0.44, 0.44))
		m.tuft(p, 3, 0.13 if tufts != 3 else 0.08, Color("6b9450"), m.vary(Color("bfd484")), 0.03)
	if tufts > 3:
		m.daisy(Vector3(0.44, 0.09, 0.40), 0.045, Color("fbf6e6"), Color("f6d36b"), 6)


## The side of a square with nothing beyond it, by whether it ends in a corner at either hand.
static func hem(left: bool, right: bool) -> String:
	return "lawn~edge" + ("_both" if left and right else "_left" if left else "_right" if right else "")


static func _lawn_edge(m: MeshKit) -> void:
	_hem(m, false, false)


static func _lawn_edge_left(m: MeshKit) -> void:
	_hem(m, true, false)


static func _lawn_edge_right(m: MeshKit) -> void:
	_hem(m, false, true)


static func _lawn_edge_both(m: MeshKit) -> void:
	_hem(m, true, true)


## Grass that rolls over the side and hangs, with earth under it, as a terrace ends. It goes round a corner by half: the
## side beyond it comes to meet it.
static func _hem(m: MeshKit, left: bool, right: bool) -> void:
	var round := 3
	var along := 4
	var ends := [round if left else 0, round if right else 0]
	var all: int = along + ends[0] + ends[1]
	var at := func(u: float, out: float, high: float) -> Vector3:
		var i := u * all
		var turn := 0.0
		var x := clampf((i - ends[0]) / along, 0.0, 1.0) - 0.5
		if i < ends[0]:
			turn = -(1.0 - i / ends[0]) * PI * 0.25
		elif i > ends[0] + along:
			turn = (i - ends[0] - along) / ends[1] * PI * 0.25
		var way := Vector3(sin(turn), 0, -cos(turn))
		var most := maxf(out, 0.0)
		var from := Vector3(x, high, -0.5)
		if out < 0.0:  # Further down it draws in, on both sides of a corner.
			from += Vector3(-out if left and x < -0.49 else out if right and x > 0.49 else 0.0, 0, -out)
		return from + way * most
	m.glow = -1.75
	m.stuff = "grass"
	m.stuff_at = func(_u: float, v: float, _p: Vector3) -> String: return "soil" if v > 0.6 else "grass"
	var deep: int = HEM.size() - 1
	m.surf(all, deep, func(u: float, v: float) -> Vector3:
		var row: Array = HEM[roundi(v * deep)]
		return at.call(u, row[0] + (0.012 * sin(u * TAU) if v > 0.2 and not left and not right else 0.0), row[1]),
		func(_u: float, v: float, p: Vector3) -> Color:
			return HomeKit.EARTH.lerp(HomeKit.SUBSOIL, smoothstep(-0.6, -2.0, p.y)).lightened(0.06 * sin(p.y * 14.0)) if v > 0.6 else HomeKit.TURF.lerp(HomeKit.DEEP, v), false, true)
	m.glow = 0.0
	m.stuff = ""
	m.stuff_at = Callable()
	for i in 9 + 3 * int(left) + 3 * int(right):
		var u := (i + m.rng.randf_range(0.2, 0.8)) / (9 + 3 * int(left) + 3 * int(right))
		var from: Vector3 = at.call(u, 0.08, -0.02)
		var way: Vector3 = (at.call(u, 0.2, -0.02) - from).normalized()
		m.blade(from, way * m.rng.randf_range(0.10, 0.2) + Vector3(m.rng.randf_range(-0.05, 0.05), m.rng.randf_range(-0.22, 0.12), 0), 0.055, HomeKit.DEEP, m.vary(Color("b3ca74")), 0.2, 0.03)


# Surfaces (core/groundwork.gd) are thin, so that rugs and paths lie over them, and run on into the next of their kind.


static func _sheet(m: MeshKit, stuff: String, tone: Color, high: float) -> void:
	m.keep_shape = true  # There can be more than a hundred in a garden.
	m.part(1, "set")
	m.stuff = stuff
	m.glow = -1.75
	m.ground = high
	m.surf(2, 2, func(u: float, v: float) -> Vector3: return Vector3(u - 0.5, high, v - 0.5),
			func(u: float, v: float, _p: Vector3) -> Color: return tone.darkened(0.08 if is_equal_approx(u, 0.5) != is_equal_approx(v, 0.5) else 0.0), false, false)
	m.glow = 0.0
	m.ground = NAN
	m.stuff = ""


static func _ground_boards(m: MeshKit) -> void:
	m.keep_shape = true
	m.part(1, "lay")
	for i in 5:
		m.box(Vector3(0, 0.004, -0.4 + i * 0.2), Vector3(0.995, 0.028, 0.188), m.vary(PLANKS[i], 0.03), Vector3.ZERO, 0.0)


## With a shell or two. The ripples are in what it is made of.
static func _ground_sand(m: MeshKit) -> void:
	_sheet(m, "sand", Color("ecd3a0"), 0.012)
	m.part(2, "hang")
	for i in 2:
		m.ball(Vector3(m.rng.randf_range(-0.4, 0.4), 0.014, m.rng.randf_range(-0.4, 0.4)), Vector3(0.036, 0.016, 0.030), [Color("fbeedd"), Color("e79a83")][i], 6, 3)


static func _ground_stone(m: MeshKit) -> void:
	_sheet(m, "soil", Color("9c9484"), 0.006)
	for i in FLAGS.size():
		m.part(2 + i / 2, "set")
		var r: Rect2 = FLAGS[i].grow(-0.012)
		m.stuff = "stone"
		m.box(Vector3(r.get_center().x - 0.5, 0.004, r.get_center().y - 0.5), Vector3(r.size.x, 0.028, r.size.y), m.vary(FLAG_TONES[i], 0.03), Vector3.ZERO, 0.004)
	m.stuff = ""


static func _ground_moss(m: MeshKit) -> void:
	_sheet(m, "moss", Color("5f8a4c"), 0.012)
	m.part(2, "hang")
	m.stuff = "moss"
	for i in 3:
		m.ball(Vector3([-0.24, 0.22, 0.02][i], 0.004, [-0.20, -0.10, 0.26][i]) + Vector3(m.rng.randf_range(-0.06, 0.06), 0, m.rng.randf_range(-0.06, 0.06)), Vector3(0.16, 0.032 + 0.012 * i, 0.14), m.vary(Color("6f9a52")), 8, 4, 0.1)
	m.stuff = ""


static func _ground_soil(m: MeshKit) -> void:
	_sheet(m, "soil", Color("7a5540"), 0.012)
	m.part(2, "hang")
	for i in 3:
		m.ball(Vector3(m.rng.randf_range(-0.42, 0.42), 0.012, m.rng.randf_range(-0.42, 0.42)), Vector3(0.030, 0.018, 0.026), m.vary(Color("936a4e")), 5, 3)


## A sod rolled up with the grass inside, tied with rope.
static func _grass_seed(m: MeshKit) -> void:
	m.part(1, "shape")
	m.surf(26, 6, func(u: float, v: float) -> Vector3:
		var a := u * TAU * 1.9
		var r := 0.045 + 0.105 * u
		return Vector3((v - 0.5) * 0.62, 0.155 + sin(a) * r, cos(a) * r), Color("8a6248"), false, true)
	m.surf(26, 6, func(u: float, v: float) -> Vector3:
		var a := u * TAU * 1.9
		var r := 0.018 + 0.105 * u
		return Vector3((v - 0.5) * 0.62, 0.155 + sin(a) * r, cos(a) * r), Color("8fb161"), false, false)
	m.part(2, "rope")
	for x: float in [-0.17, 0.17]:
		m.tube(range(13).map(func(i: int) -> Vector3: return Vector3(x, 0.155 + sin(i * TAU / 12.0) * 0.160, cos(i * TAU / 12.0) * 0.160)), range(13).map(func(_i: int) -> float: return 0.014), HomeKit.ROPE, 5, 12)
	m.part(3, "hang")
	for i in 16:
		var s := -1.0 if i % 2 else 1.0
		var a := i * 2.4
		m.blade(Vector3(s * 0.30, 0.155 + sin(a) * 0.09, cos(a) * 0.09), Vector3(s * 0.10, 0.03, 0.02 * cos(a)), 0.04, Color("6b9450"), Color("b3ca74"), 0.2, 0.0)


## Two thin logs, end to end, held by pegs. It lies along one side of its tile.
static func _log_edging(m: MeshKit) -> void:
	for i in 2:
		m.part(1 + i, "lay")
		var x := -0.25 + i * 0.5
		m.tube([Vector3(x - 0.245, 0.055, -0.5), Vector3(x + 0.245, 0.055, -0.5)], [0.056, 0.060] if i else [0.061, 0.055], m.vary([HomeKit.WOOD, HomeKit.PALE_WOOD][i], 0.03), 9, 2)
	m.part(3, "post")
	for x: float in [-0.36, 0.0, 0.36]:
		m.stick(Vector3(x, -0.03, -0.5 + (0.062 if x != 0.0 else -0.062)), Vector3(x, 0.125, -0.5 + (0.066 if x != 0.0 else -0.066)), 0.020, HomeKit.DARK_WOOD, 6)


static func _pebble_edging(m: MeshKit) -> void:
	var tones := [HomeKit.STONE, HomeKit.DARK_STONE, HomeKit.CREAM]
	for i in 7:
		m.part(1 + i / 3, "set")
		var x := -0.43 + i * 0.1433
		var r := 0.068 + 0.010 * sin(i * 2.3)
		m.ball(Vector3(x, 0.042, -0.5 + 0.010 * sin(i * 1.7)), Vector3(r * 1.05, 0.060 + 0.014 * cos(i * 1.9), r * 0.88), m.vary(tones[(i * 2) % 3], 0.04), 10, 7, 0.06)


# --- Sand ---------------------------------------------------------------------------------------------------------------


static func _sand_garden(m: MeshKit) -> void:
	_tray(m)
	for i in 9:  # Waves from side to side, that part round the rocks.
		var z := -0.70 + i * 0.175
		_ridge(m, range(33).map(func(j: int) -> Vector3:
			var x := lerpf(-0.80, 0.80, j / 32.0)
			var p := Vector3(x, 0, z + 0.045 * sin(x * 7.5))
			for rock: Array in ROCKS:
				var d: Vector3 = p - rock[0]
				var near: float = rock[1] + 0.05
				if absf(d.x) < near * 1.9:
					p.z += signf(d.z) * maxf(0.0, near * sqrt(maxf(0.0, 1.0 - pow(d.x / (near * 1.9), 2.0))) - absf(d.z)) * 0.9
			return p))


static func _sand_garden_rings(m: MeshKit) -> void:
	_tray(m)
	for i in ROCKS.size():
		for k in 6:
			var r: float = ROCKS[i][1] + 0.075 + k * 0.115
			var count := maxi(16, roundi(r * 44.0))
			_broken(m, range(count + 1).map(func(j: int) -> Vector3: return ROCKS[i][0] + Vector3(cos(j * TAU / count), 0, sin(j * TAU / count)) * r), func(p: Vector3) -> bool:
				return range(ROCKS.size()).all(func(o: int) -> bool: return o == i or p.distance_to(ROCKS[o][0]) - ROCKS[o][1] > r - ROCKS[i][1] + 0.05))


static func _sand_garden_spiral(m: MeshKit) -> void:
	_tray(m)
	_broken(m, range(121).map(func(j: int) -> Vector3:
		var a := 1.2 + pow(j / 120.0, 0.62) * TAU * 6.4
		return Vector3(cos(a), 0, sin(a)) * (0.02 + a * 0.0245)), _clear_of_rocks)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_broken(m, range(9).map(func(j: int) -> Vector3:
			var a := j / 8.0 * PI * 0.5
			return Vector3(s.x * (0.82 - 0.22 * cos(a)), 0, s.y * (0.82 - 0.22 * sin(a)))), _clear_of_rocks)


## Rows of half circles, each row in the gaps of the last, like the scales of a fish.
static func _sand_garden_scales(m: MeshKit) -> void:
	_tray(m)
	for row in 5:
		for i in 5:
			var at := Vector3(-0.80 + i * 0.40 + (0.20 if row % 2 else 0.0), 0, 0.80 - row * 0.32)
			for r: float in [0.205, 0.105]:
				_broken(m, range(11).map(func(j: int) -> Vector3: return at + Vector3(-cos(j * PI / 10.0) * r, 0, -sin(j * PI / 10.0) * r * 1.45)), _clear_of_rocks)


static func _clear_of_rocks(p: Vector3) -> bool:
	return ROCKS.all(func(rock: Array) -> bool: return p.distance_to(rock[0]) > rock[1] + 0.035)


## Draws only as much of a ridge as lies on the sand and where `ok` allows it.
static func _broken(m: MeshKit, line: Array, ok: Callable) -> void:
	var piece := []
	for p: Vector3 in line:
		if absf(p.x) < 0.815 and absf(p.z) < 0.815 and ok.call(p):
			piece.append(p)
			continue
		if piece.size() > 2:
			_ridge(m, piece)
		piece = []
	if piece.size() > 2:
		_ridge(m, piece)


## One raised line that the rake leaves between its teeth.
static func _ridge(m: MeshKit, line: Array) -> void:
	var n := line.size() - 1
	m.glow = -1.75
	m.surf(n, 2, func(u: float, v: float) -> Vector3:
		var i := roundi(u * n)
		var along: Vector3 = (line[mini(i + 1, n)] - line[maxi(i - 1, 0)]).normalized()
		var thin := smoothstep(0.0, 0.12, minf(u, 1.0 - u) + 0.03)
		return line[i] + along.cross(Vector3.UP) * (v - 0.5) * 0.070 * thin + Vector3(0, 0.094 + 0.024 * thin * (1.0 - absf(v - 0.5) * 2.0), 0),
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("fff6df") if absf(v - 0.5) < 0.1 else Color("cfae74"), false, false)
	m.glow = 0.0


## A shallow box of pale sand with three mossy rocks in it.
static func _tray(m: MeshKit) -> void:
	m.part(1, "lay")
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(-0.97, 0.075, s * 0.905), Vector3(0.97, 0.075, s * 0.905)], [0.078, 0.078], m.vary(HomeKit.WOOD, 0.03), 10, 2)
	m.part(2, "lay")
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.905, 0.080, -0.88), Vector3(s * 0.905, 0.080, 0.88)], [0.074, 0.074], m.vary(HomeKit.WOOD.lightened(0.06), 0.03), 10, 2)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		m.ball(Vector3(s.x * 0.905, 0.085, s.y * 0.905), Vector3(0.092, 0.095, 0.092), HomeKit.DARK_WOOD, 9, 6)
	m.part(3, "set")
	m.glow = -1.75
	m.surf(8, 8, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 1.72, 0.095, (v - 0.5) * 1.72), func(_u: float, _v: float, _p: Vector3) -> Color: return m.vary(Color("f3deae"), 0.012), false, false)
	m.glow = 0.0
	m.part(4, "set")
	for rock: Array in ROCKS:
		var r: float = rock[1]
		var tall: float = rock[2]
		m.ball(rock[0] + Vector3(0, 0.08 + tall * 0.25, 0), Vector3(r, tall * 0.75, r * 0.86), m.vary(HomeKit.DARK_STONE, 0.03), 13, 8, 0.07)
		m.ball(rock[0] + Vector3(-r * 0.2, 0.08 + tall * 0.66, r * 0.05), Vector3(r * 0.66, tall * 0.36, r * 0.58), HomeKit.LEAF, 10, 6, 0.08)


## It lies along the edge, teeth up, until somebody uses it.
static func _sand_garden__rake(m: MeshKit) -> void:
	m.part(1, "lay")
	m.stick(Vector3(0.905, 0.185, 0.72), Vector3(0.905, 0.185, -0.55), 0.024, HomeKit.PALE_WOOD, 8)
	m.stick(Vector3(0.76, 0.185, -0.56), Vector3(0.985, 0.185, -0.56), 0.028, HomeKit.CORAL, 8)
	for i in 4:
		m.stick(Vector3(0.785 + i * 0.060, 0.185, -0.56), Vector3(0.785 + i * 0.060, 0.255, -0.59), 0.013, HomeKit.CORAL, 5)


# --- Cloth --------------------------------------------------------------------------------------------------------------


## Wound out of a rope of rags, with one big daisy worked into the middle.
static func _round_rug(m: MeshKit) -> void:
	_round(m, 1.0)


static func _small_round_rug(m: MeshKit) -> void:
	_round(m, 0.49)


static func _large_round_rug(m: MeshKit) -> void:
	_round(m, 1.51)


static func _round(m: MeshKit, big: float) -> void:
	m.glow = -1.75
	var bands := [RUG, RUG, RUG, RUG, RUG, RUG, HomeKit.CREAM, HomeKit.GOLD, HomeKit.SEA]
	for band in 9:
		m.part(1 + band / 3, "rope")
		m.surf(40, 2, func(u: float, v: float) -> Vector3:
			var r := (band + v) / 9.0 * 0.93 * big
			if band == 8 and v == 1.0:  # A scalloped edge.
				r += 0.045 * big * absf(sin(u * 20.0 * PI))
			return Vector3(cos(u * TAU) * r, 0.026 + (0.018 if roundi(v * 2.0) == 1 else 0.0) - (0.018 if band == 8 and v == 1.0 else 0.0), sin(u * TAU) * r), m.vary(bands[band], 0.03), true, false)
	m.part(4, "hang")
	for i in 10:
		var a := i * TAU / 10.0
		var way := Vector3(cos(a), 0, sin(a))
		m.surf(8, 2, func(u: float, v: float) -> Vector3:
			var b := u * TAU
			return (way * (0.33 + cos(b) * 0.20 * v) + way.cross(Vector3.UP) * sin(b) * 0.080 * v * (1.0 + 0.25 * cos(b))) * big + Vector3(0, 0.050 - 0.004 * v, 0), HomeKit.CREAM, true, false)
	m.surf(16, 2, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * 0.155 * big * v, 0.058 - 0.008 * v, sin(u * TAU) * 0.155 * big * v), HomeKit.GOLD, true, false)


## A long woven runner with diamonds down the middle. Each colour is a piece of its own, so that the edges are clean.
static func _long_mat(m: MeshKit) -> void:
	_mat(m, 1.35, 4)


static func _short_mat(m: MeshKit) -> void:
	_mat(m, 0.85, 2)


static func _longest_mat(m: MeshKit) -> void:
	_mat(m, 1.85, 6)


static func _mat(m: MeshKit, half: float, diamonds: int) -> void:
	m.glow = -1.75
	m.part(1, "rope")
	var strip := func(x0: float, x1: float, z0: float, z1: float, color: Color, lift: float) -> void:
		m.surf(maxi(1, roundi((x1 - x0) * 12.0)), maxi(1, roundi((z1 - z0) * 5.0)), func(u: float, v: float) -> Vector3: return _mat_at(lerpf(x0, x1, u), lerpf(z0, z1, v), lift), color, false, false)
	strip.call(-half, half, -0.42, 0.42, HomeKit.SEA, 0.0)
	for s: float in [-1.0, 1.0]:
		strip.call(-half, half, minf(s * 0.38, s * 0.33), maxf(s * 0.38, s * 0.33), HomeKit.CREAM, 0.004)
		for i in 3:
			var x := s * (half - 0.08 - i * 0.10)
			strip.call(x - 0.05, x + 0.05, -0.42, 0.42, [HomeKit.CORAL, HomeKit.CREAM, HomeKit.GOLD][i], 0.007)
	for i in diamonds:
		var middle := (i - (diamonds - 1) * 0.5) * 0.5
		for ring: Array in [[1.0, HomeKit.CREAM, 0.004], [0.60, HomeKit.CORAL, 0.007], [0.28, HomeKit.GOLD, 0.010]]:
			m.surf(4, 4, func(u: float, v: float) -> Vector3:  # A square stood on its corner.
				return _mat_at(middle + (u - v) * 0.235 * ring[0], (u + v - 1.0) * 0.29 * ring[0], ring[2]), ring[1], false, false)
	m.part(2, "hang")
	for i in 13:
		for s: float in [-1.0, 1.0]:
			var z := -0.39 + i * 0.065
			m.stick(Vector3(s * (half - 0.01), 0.032, z), Vector3(s * (half + 0.11), 0.014, z + 0.01 * sin(i * 3.0)), 0.013, HomeKit.CREAM, 4)


static func _mat_at(x: float, z: float, lift: float) -> Vector3:
	return Vector3(x, 0.034 + 0.005 * sin(x * 5.0 + z * 3.0) + lift, z)


static func _cloth_at(u: float, v: float) -> Vector3:
	var x := (u - 0.5) * 1.88
	var z := (v - 0.5) * 1.88
	var edge := maxf(absf(u - 0.5), absf(v - 0.5)) * 2.0
	return Vector3(x + 0.015 * sin(z * 9.0) * edge, 0.028 + 0.010 * sin(x * 6.0 + z * 3.0) + 0.006 * sin(z * 11.0) - 0.010 * smoothstep(0.9, 1.0, edge), z + 0.015 * sin(x * 8.0) * edge)


static func _picnic_blanket_bare(m: MeshKit) -> void:
	_picnic_basket(m)


## A checked cloth thrown down not quite straight, and a basket with a lid at the back corner.
static func _picnic_blanket(m: MeshKit) -> void:
	m.part(1, "drape")
	m.glow = -1.75
	for a in 8:  # A square at a time, so that the checks have clean edges.
		for b in 8:
			var color := HomeKit.CORAL if a % 2 and b % 2 else HomeKit.CORAL.lerp(HomeKit.CREAM, 0.50) if a % 2 or b % 2 else HomeKit.CREAM
			m.surf(3, 3, func(u: float, v: float) -> Vector3: return _cloth_at((a + u) / 8.0, (b + v) / 8.0), m.vary(color, 0.01), false, false)
	m.glow = 0.0
	_picnic_basket(m)


static func _picnic_basket(m: MeshKit) -> void:
	m.xf = Transform3D(Basis(Vector3.UP, 0.62), Vector3(-0.765, 0.03, -0.765))
	var cane := Color("c08a4c")
	m.part(2, "shape")
	var weave := func(u: float, v: float, _p: Vector3) -> Color: return cane.darkened(0.18 if (int(u * 19.9) + int(v * 4.9)) % 2 else 0.0)
	m.surf(20, 5, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := pow(pow(absf(cos(a)), 3.5) + pow(absf(sin(a)), 3.5), -1.0 / 3.5) * (0.88 + 0.12 * v)
		return Vector3(cos(a) * k * 0.185, 0.165 * v, sin(a) * k * 0.135), weave, true)
	m.part(3, "lay")
	m.ball(Vector3(0, 0.165, 0), Vector3(0.200, 0.040, 0.150), cane.lightened(0.10), 16, 6)
	m.surf(5, 5, func(u: float, v: float) -> Vector3:  # A cloth shut in the lid.
		return Vector3((u - 0.5) * 0.17, 0.172 - 0.085 * v * v, 0.128 + 0.030 * smoothstep(0.0, 0.4, v)), HomeKit.CREAM, false, false)
	m.part(4, "hang")
	m.tube([Vector3(-0.185, 0.13, 0), Vector3(-0.150, 0.26, 0), Vector3(0, 0.315, 0), Vector3(0.150, 0.26, 0), Vector3(0.185, 0.13, 0)], [0.016, 0.016, 0.018, 0.016, 0.016], cane.darkened(0.12), 6, 12)
	m.xf = Transform3D.IDENTITY


## Two posts, with a string of flags between them that hangs in a separate piece.
static func _bunting(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.part(1 if s < 0.0 else 2, "post")
		m.tube([Vector3(s * 1.385, 0, 0), Vector3(s * 1.385, 2.19, 0)], [0.058, 0.044], HomeKit.PALE_WOOD, 9, 1)
		m.ball(Vector3(s * 1.385, 2.225, 0), Vector3(0.072, 0.070, 0.072), HomeKit.GOLD, 11, 7)
		m.ball(Vector3(s * 1.385, 0.03, 0), Vector3(0.105, 0.065, 0.105), HomeKit.STONE, 11, 6, 0.05)
		HomeKit.binding(m, Vector3(s * 1.385, 2.12, 0), 0.054, 0.07, 3)


static func _string_at(t: float) -> Vector3:
	return Vector3(lerpf(-1.36, 1.36, t), 2.12 - 0.60 * t * (1.0 - t), 0)


static func _bunting__flags(m: MeshKit) -> void:
	m.part(1, "rope")
	m.tube(range(9).map(func(i: int) -> Vector3: return _string_at(i / 8.0)), range(9).map(func(_i: int) -> float: return 0.012), HomeKit.ROPE, 5, 16)
	m.part(2, "hang")
	var tones := [HomeKit.CORAL, HomeKit.CREAM, HomeKit.GOLD, HomeKit.CORAL, HomeKit.SEA]
	for i in 11:
		var a := _string_at((i + 0.10) / 11.0)
		var b := _string_at((i + 0.90) / 11.0)
		var color: Color = tones[i % 5]
		m.surf(6, 5, func(u: float, v: float) -> Vector3:
			var top := a.lerp(b, u)
			var tip := (a + b) * 0.5 - Vector3(0, 0.235, 0)
			return top.lerp(tip, v) + Vector3(0, 0, 0.022 * sin(u * PI * 2.0 + i) * sin(v * PI) + 0.004), func(_u: float, v: float, _p: Vector3) -> Color: return color.darkened(0.14) if v < 0.12 else color,
			false, false, func(_u: float, v: float) -> float: return 0.035 * v)


## Seen from above, so it is one sheet: dark in the middle of a pond, and pale along the bank.
static func _ground_water(m: MeshKit) -> void:
	m.keep_shape = true
	m.part(1, "set")
	m.surf(4, 4, func(u: float, v: float) -> Vector3: return Vector3(u - 0.5, 0.014, v - 0.5), func(u: float, v: float, _p: Vector3) -> Color:
			return Color("4a9c98").lerp(Color("8ccdb8"), 0.45 * (0.5 + 0.5 * sin(u * TAU) * sin(v * TAU))), false, false)


static func _ground_water_bank(m: MeshKit) -> void:
	m.keep_shape = true
	m.part(1, "set")
	m.surf(5, 2, func(u: float, v: float) -> Vector3: return Vector3(u - 0.5, 0.017, -0.5 + v * (0.30 + 0.05 * sin(u * PI))), func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("d3efdc").lerp(Color("59a8a2"), smoothstep(0.1, 1.0, v)), false, false)
	m.part(2, "set")
	m.stuff = "stone"
	for i in 5:
		var big := 0.5 + 0.5 * sin(i * 2.7 + 0.6)
		m.ball(Vector3(-0.42 + i * 0.21, 0.004, -0.47 + 0.03 * sin(i * 4.1)), Vector3(0.115 + 0.02 * big, 0.045 + 0.025 * big, 0.075 + 0.02 * big), m.vary(HomeKit.STONE.lerp(Color("8f8478"), big * 0.6), 0.04), 7, 4, 0.06)
	m.stuff = ""


static func _ground_water_lily(m: MeshKit) -> void:
	m.keep_shape = true
	m.part(1, "hang")
	for i in 3:  # A ring or two going out from it.
		var r := 0.27 + 0.055 * i
		m.surf(9, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * 1.7 + i * 2.1) * (r + 0.012 * v), 0.020, sin(u * 1.7 + i * 2.1) * (r + 0.012 * v)), Color("d3efdc"), false, false)
	for each: Array in [[Vector3(-0.12, 0.026, 0.08), 0.15], [Vector3(0.15, 0.024, -0.10), 0.11]]:
		m.surf(9, 1, func(u: float, v: float) -> Vector3:
			var a := 0.35 + u * (TAU - 0.7)
			return each[0] + Vector3(cos(a), 0.05 * (1.0 - v), sin(a)) * (each[1] as float) * (1.0 - v), Color("5f9a4a"), false, false)
	m.daisy(Vector3(-0.10, 0.05, 0.08), 0.055, Color("fbdce4"), Color("f6d36b"), 7)


# The same grounds with something on them: flat, without what lies about, because a full garden has a hundred of them.


static func _ground_sand_under(m: MeshKit) -> void:
	_sheet(m, "sand", Color("ecd3a0"), 0.012)


static func _ground_moss_under(m: MeshKit) -> void:
	_sheet(m, "moss", Color("5f8a4c"), 0.012)


static func _ground_soil_under(m: MeshKit) -> void:
	_sheet(m, "soil", Color("7a5540"), 0.012)


static func _ground_boards_under(m: MeshKit) -> void:
	_sheet(m, "soil", Color("5d4630"), 0.004)
	for i in 5:
		_flat(m, "wood", Rect2(0.0, 0.006 + i * 0.2, 1.0, 0.188), m.vary(PLANKS[i], 0.03))


static func _ground_stone_under(m: MeshKit) -> void:
	_sheet(m, "soil", Color("9c9484"), 0.006)
	for i in FLAGS.size():
		_flat(m, "stone", FLAGS[i].grow(-0.012), m.vary(FLAG_TONES[i], 0.03))


static func _flat(m: MeshKit, stuff: String, r: Rect2, tone: Color) -> void:
	m.stuff = stuff
	m.surf(1, 1, func(u: float, v: float) -> Vector3: return Vector3(r.position.x - 0.5 + u * r.size.x, 0.018, r.position.y - 0.5 + v * r.size.y), tone, false, false)
	m.stuff = ""
