extends RefCounted
## Planters, and what brings flowers, water, birds and bees into a garden. See FurnitureModels for what these constants mean.

const HEIGHT := {"trough": 0.55, "barrow": 0.62, "rain_barrel": 0.95, "bird_bath": 0.86, "trellis": 1.52, "scarecrow": 1.74, "beehive": 1.06, "leaf_heap": 0.72,
	"flower_stand": 0.96, "stone_planter": 0.50, "glasshouse_frame": 0.68,
	"small_garden_bed": 0.30, "garden_bed": 0.30, "long_garden_bed": 0.30, "corner_garden_bed": 0.30, "large_garden_bed": 0.30}
const UNDER := {"trough": [1.55, 0.58, 0.78], "barrow": [1.10, 0.50, 0.70], "rain_barrel": [0.52, 0.50, 0.82], "bird_bath": [0.40, 0.40, 0.80],
	"trellis": [0.56, 0.30, 0.70], "scarecrow": [0.34, 0.32, 0.72], "beehive": [0.46, 0.44, 0.74], "leaf_heap": [0.54, 0.52, 0.80], "flower_stand": [0.56, 0.52, 0.76],
	"stone_planter": [1.06, 1.06, 0.78], "glasshouse_frame": [1.10, 0.56, 0.80],
	"small_garden_bed": [1.05, 0.55, 0.72], "garden_bed": [1.05, 1.05, 0.72], "long_garden_bed": [2.05, 0.55, 0.72], "corner_garden_bed": [1.05, 1.05, 0.40], "large_garden_bed": [2.05, 1.05, 0.72]}
const MATTER := {"trough": "wood", "barrow": "wood", "rain_barrel": "wood", "bird_bath": "stone", "trellis": "wood", "scarecrow": "cloth", "beehive": "wood", "leaf_heap": "wood",
	"flower_stand": "wood", "stone_planter": "stone", "glasshouse_frame": "wood", "small_garden_bed": "wood", "garden_bed": "wood", "long_garden_bed": "wood", "corner_garden_bed": "wood", "large_garden_bed": "wood"}
const SOIL := {"trough": 0.38, "barrow": 0.46, "stone_planter": 0.36, "glasshouse_frame": 0.24, "small_garden_bed": 0.21, "garden_bed": 0.21, "long_garden_bed": 0.21, "corner_garden_bed": 0.21, "large_garden_bed": 0.21}
## Planters are touched along their front, so that a small plant in one can still be touched itself.
const TOUCH := {
	"trough": [Vector3(-1.0, 0.18, 0.46), Vector3(0, 0.18, 0.46), Vector3(1.0, 0.18, 0.46), Vector3(-1.0, 0.18, -0.46), Vector3(0, 0.18, -0.46), Vector3(1.0, 0.18, -0.46)],
	"barrow": [Vector3(-0.5, 0.26, 0.42), Vector3(0.5, 0.26, 0.42), Vector3(-0.5, 0.26, -0.42), Vector3(0.5, 0.26, -0.42)],
	"stone_planter": [Vector3(0, 0.2, 0.93), Vector3(0, 0.2, -0.93), Vector3(0.93, 0.2, 0), Vector3(-0.93, 0.2, 0), Vector3(0.66, 0.2, 0.66), Vector3(-0.66, 0.2, 0.66)],
	"glasshouse_frame": [Vector3(-0.5, 0.18, 0.44), Vector3(0.5, 0.18, 0.44), Vector3(0, 0.5, 0), Vector3(-0.5, 0.35, -0.44), Vector3(0.5, 0.35, -0.44)],
	"small_garden_bed": [Vector3(-0.5, 0.16, 0.44), Vector3(0.5, 0.16, 0.44), Vector3(-0.5, 0.16, -0.44), Vector3(0.5, 0.16, -0.44)],
	"garden_bed": [Vector3(-0.5, 0.16, 0.94), Vector3(0.5, 0.16, 0.94), Vector3(-0.5, 0.16, -0.94), Vector3(0.5, 0.16, -0.94), Vector3(0.94, 0.16, -0.5), Vector3(-0.94, 0.16, -0.5), Vector3(-0.94, 0.16, 0.5), Vector3(0.94, 0.16, 0.5)],
	"long_garden_bed": [Vector3(-1.5, 0.16, 0.44), Vector3(-0.5, 0.16, 0.44), Vector3(0.5, 0.16, 0.44), Vector3(1.5, 0.16, 0.44), Vector3(-1.5, 0.16, -0.44), Vector3(-0.5, 0.16, -0.44), Vector3(0.5, 0.16, -0.44), Vector3(1.5, 0.16, -0.44)],
	"corner_garden_bed": [Vector3(-0.5, 0.16, 0.94), Vector3(0.5, 0.16, 0.05), Vector3(-0.5, 0.16, -0.94), Vector3(0.5, 0.16, -0.94), Vector3(0.94, 0.16, -0.5), Vector3(-0.94, 0.16, -0.5), Vector3(-0.94, 0.16, 0.5)],
	"large_garden_bed": [Vector3(-1.5, 0.16, 0.94), Vector3(-0.5, 0.16, 0.94), Vector3(0.5, 0.16, 0.94), Vector3(1.5, 0.16, 0.94), Vector3(-1.5, 0.16, -0.94), Vector3(-0.5, 0.16, -0.94), Vector3(0.5, 0.16, -0.94), Vector3(1.5, 0.16, -0.94), Vector3(1.94, 0.16, -0.5), Vector3(-1.94, 0.16, -0.5), Vector3(-1.94, 0.16, 0.5), Vector3(1.94, 0.16, 0.5)],
	"scarecrow": [Vector3(0, 1.40, 0), Vector3(0, 0.85, 0)],
	"trellis": [Vector3(0, 0.45, 0), Vector3(0, 1.05, 0)],
	"flower_stand": [Vector3(0, 0.35, 0.25), Vector3(0, 0.75, -0.05), Vector3(0, 1.05, -0.25)],
	"beehive": [Vector3(0, 0.45, 0.1), Vector3(0, 0.8, 0)]}
const PAINT := {"barrow": Color("5f9aa3"), "bird_bath": Color("4f96a0"), "flower_stand": Color("e3dcc4"), "beehive": Color("d9694a"),
	"glasshouse_frame": Color("7fa88a"), "rain_barrel": Color("6fa0a8"), "scarecrow": Color("d9694a")}
const MOVES := {"glasshouse_frame": {"lid": Vector3(0, 0.62, -0.43)}}

const WATER := {"bird_bath": 0.75}  ## How high a frog sits in it. See Home.

const SOIL_COLOR := Color("5b3d2d")
const MOSS := Color("6f9a55")
const STRAW := Color("dcb765")
const SACK := Color("cdb083")

const LID_OPEN := -1.02  ## How far round the lid of the frame goes, in radians.
const ROOM := 0.46  ## The tallest plant the lid can be shut over.

## Where the five jars of the stand are, where a bunch comes out of each.
const JARS := [Vector3(-0.27, 0.36, 0.31), Vector3(0.27, 0.36, 0.31), Vector3(0, 0.60, 0.03), Vector3(-0.25, 0.86, -0.25), Vector3(0.25, 0.86, -0.25)]
const ARMS := [Vector3(-0.41, 1.125, 0.0), Vector3(0.41, 1.125, 0.0)]  ## Where birds sit on the scarecrow.
const WATER_AT := 0.765  ## How high the water in the bath is.
const RAISED := 0.14  ## How much higher than a person the scarecrow stands.
const DOOR := Vector3(0, 0.56, 0.30)  ## Where bees go in.

## What can stand in a jar or climb: how it is drawn, its colour and its middle.
const BLOOMS := {
	"pigface": ["daisy", Color("ea5a9d"), Color("fbe59a"), 11],
	"sea_daisy": ["daisy", Color("f5c93a"), Color("c07a2c"), 9],
	"fan_flower": ["daisy", Color("9a7be0"), Color("f2c94a"), 7],
	"paper_daisy": ["daisy", Color("fbe9c0"), Color("e09a32"), 12],
	"beach_glory": ["trumpet", Color("8456c2"), Color("f3dcf2"), 5],
	"moonflower": ["trumpet", Color("fbf6e6"), Color("cfdf9a"), 5],
	"ginger": ["torch", Color("d93c3a"), Color("f2947a"), 6],
	"coast_rosemary": ["sprig", Color("7f8fd6"), Color("f4ecff"), 5],
	"banksia": ["cone", Color("e08a35"), Color("b5522f"), 0],
	"grass_tree": ["spike", Color("f0e6b4"), Color("b8a458"), 0],
	"coral_daisy": ["daisy", Color("f28c74"), Color("fbe59a"), 11],
	"blue_glory": ["trumpet", Color("3f6fd0"), Color("f3dcf2"), 5],
	"blush_moonflower": ["trumpet", Color("f0b3bd"), Color("fbf1d8"), 5],
	"plum_ginger": ["torch", Color("7d2c58"), Color("c9688a"), 6],
	"sky_daisy": ["daisy", Color("a4cfe6"), Color("e09a32"), 12],
	"lagoon_daisy": ["daisy", Color("3fae9c"), Color("f2d774"), 9],
	"midnight_glory": ["trumpet", Color("2b2a52"), Color("f3dcf2"), 5],
}


static func blooms(id: String) -> bool:
	return BLOOMS.has(id)


# --- Shapes -------------------------------------------------------------------------------------------------------------


## A tub of any roundness: `rings` is a list of [height, half width, half depth, colour] from the foot up and back down
## inside. `square` is 2 for an oval and more for squarer corners. `tilt` lowers the front by so much for each metre.
static func _tub(m: MeshKit, at: Vector3, rings: Array, square := 4.0, sides := 28, tilt := 0.0) -> void:
	m.surf(sides, rings.size() - 1, func(u: float, v: float) -> Vector3:
		var r: Array = rings[roundi(v * (rings.size() - 1))]
		var c := cos(u * TAU)
		var s := sin(u * TAU)
		var k := pow(pow(absf(c), square) + pow(absf(s), square), -1.0 / square)
		var z: float = s * k * r[2]
		return at + Vector3(c * k * r[1], r[0] - (tilt * (z + r[2]) if r.size() > 4 else 0.0), z),
		func(_u: float, v: float, _p: Vector3) -> Color: return rings[roundi(v * (rings.size() - 1))][3], true)


## A ring of `thick` lying flat about `at`.
static func _hoop(m: MeshKit, at: Vector3, radius: float, thick: float, tall: float, color: Color, sides := 20) -> void:
	m.surf(sides, 6, func(u: float, v: float) -> Vector3:
		var a := v * TAU
		var r := radius + thick * cos(a)
		return at + Vector3(cos(u * TAU) * r, tall * sin(a), sin(u * TAU) * r), color, true)


static func _tufts(m: MeshKit, at: Vector3, count: int, long: float, color: Color, down := 0.0) -> void:
	for i in count:
		var a := i * TAU / count + 0.3
		m.blade(at, Vector3(cos(a) * 0.7, 0.55 - down, sin(a) * 0.7) * long, long * 0.20, color.darkened(0.12), m.vary(color.lightened(0.15), 0.05), 0.25, 0.0)


# --- Planters -----------------------------------------------------------------------------------------------------------


## A washed-up trunk, hollowed out, on two rounds of itself.
static func _trough(m: MeshKit) -> void:
	for x: float in [-0.88, 0.88]:
		m.part(1, "lay")
		m.tube([Vector3(x, 0.075, -0.46), Vector3(x, 0.075, 0.46)], [0.085, 0.085], HomeKit.DARK_WOOD, 9, 1)
	var bark := Color("a07c58")
	var pale := Color("dcc193")
	# Round the log and in over its rim: [height, half depth, colour].
	var line := [[0.46, 0.420, bark], [0.34, 0.462, bark], [0.20, 0.440, bark], [0.09, 0.32, bark], [0.045, 0.12, bark]]
	var inner := [[0.505, 0.405, pale], [0.505, 0.345, pale], [0.38, 0.325, SOIL_COLOR], [0.395, 0.12, SOIL_COLOR]]
	var ring := []
	for p: Array in inner.slice(0) :
		ring.push_front([p[0], p[1], p[2]])  # From the middle of the soil out to the rim on one side,
	ring.append_array(line)  # down round the outside,
	for i in range(line.size() - 1, -1, -1):
		ring.append([line[i][0], -line[i][1], line[i][2]])
	for p: Array in inner:
		ring.append([p[0], -p[1], p[2]])
	m.part(2, "lay")
	m.surf(18, ring.size() - 1, func(u: float, v: float) -> Vector3:
		var p: Array = ring[roundi(v * (ring.size() - 1))]
		var x := (u - 0.5) * 2.0
		var k := 1.0 + 0.035 * sin(x * 4.0 + 1.0) - 0.05 * pow(absf(x), 6.0)
		return Vector3(x * 1.42, p[0] + 0.012 * sin(x * 5.0) * float(p[0] > 0.42), p[1] * k),
		func(u: float, v: float, _p: Vector3) -> Color:
			var c: Color = ring[roundi(v * (ring.size() - 1))][2]
			return c.darkened(0.13 if (roundi(u * 18.0) * 5 + roundi(v * 17.0) * 3) % 4 == 0 else 0.0) if c == bark else c, false, true)
	for s: float in [-1.0, 1.0]:  # The two ends, sawn off, with their rings showing.
		m.part(3, "lay")
		m.surf(22, 8, func(u: float, v: float) -> Vector3:
			var r: float = [0.0, 0.16, 0.30, 0.42, 0.455, 0.455, 0.40, 0.2, 0.0][roundi(v * 8)]
			var x: float = [1.475, 1.475, 1.472, 1.465, 1.445, 1.36, 1.345, 1.345, 1.345][roundi(v * 8)]
			var a := u * TAU
			return Vector3(s * x, minf(0.515 - 0.02 * float(r < 0.42), 0.285 + sin(a) * r * 0.92 + 0.02), cos(a) * r),
			func(_u: float, v: float, _p: Vector3) -> Color:
				var i := roundi(v * 8)
				return bark if i in [4, 5] else ([pale, pale.darkened(0.16), pale, pale.darkened(0.10)][i] if i < 4 else pale.darkened(0.06)), true)
	m.part(4, "hang")  # A side branch that never noticed.
	m.tube([Vector3(1.00, 0.40, 0.38), Vector3(1.09, 0.49, 0.42), Vector3(1.12, 0.58, 0.42)], [0.055, 0.04, 0.03], bark, 7, 5)
	for a: float in [0.2, 1.8, 3.4]:
		m.blade(Vector3(1.12, 0.58, 0.42), Vector3(cos(a) * 0.09, 0.09, sin(a) * 0.04), 0.045, MOSS, Color("b5d47a"), 0.2, 0.01)
	for p: Vector3 in [Vector3(-0.62, 0.13, 0.42), Vector3(-0.44, 0.10, 0.385), Vector3(-0.54, 0.22, 0.455)]:
		m.ball(p, Vector3(0.085, 0.045, 0.035), m.vary(MOSS, 0.04), 8, 5)


const IN_BED := 0.74  ## How large a plant is drawn in a garden bed, where two stand on a tile.


static func room(thing: Dictionary) -> Vector2:
	return Vector2(SOIL.get(thing.id, 0.36), IN_BED if thing.id.ends_with("garden_bed") else 1.0)


static func _small_garden_bed(m: MeshKit) -> void:
	_bed(m, [Rect2(-1, -0.5, 2, 1)])


static func _garden_bed(m: MeshKit) -> void:
	_bed(m, [Rect2(-1, -1, 2, 2)])


static func _long_garden_bed(m: MeshKit) -> void:
	_bed(m, [Rect2(-2, -0.5, 4, 1)])


static func _corner_garden_bed(m: MeshKit) -> void:
	_bed(m, [Rect2(-1, -1, 2, 1), Rect2(-1, 0, 1, 1)])


static func _large_garden_bed(m: MeshKit) -> void:
	_bed(m, [Rect2(-2, -1, 4, 2)])


## Boards on edge between short round posts, with raked earth in between. The second of two pieces lies in front of the
## first, along its left end.
static func _bed(m: MeshKit, over: Array) -> void:
	const IN := 0.07  ## How far inside its tiles the boards stand.
	var back: Rect2 = over[0].grow(-IN)
	var points := [back.position, Vector2(back.end.x, back.position.y), back.end, Vector2(back.position.x, back.end.y)]
	if over.size() > 1:
		var front: Rect2 = over[1].grow(-IN)
		points = [back.position, Vector2(back.end.x, back.position.y), back.end, Vector2(front.end.x, back.end.y), front.end, Vector2(front.position.x, front.end.y)]
	for i in over.size():
		m.part(1 + i, "dig")
		var r: Rect2 = over[i].grow(-IN)
		if i > 0:
			r = Rect2(r.position.x, back.end.y, r.size.x, r.end.y - back.end.y)
		var rows := roundi(r.size.y * 4.0) * 2
		m.surf(maxi(4, roundi(r.size.x * 4.0)), rows, func(u: float, v: float) -> Vector3:
			var p := r.position + Vector2(u, v) * r.size
			return Vector3(p.x, 0.205 + 0.014 * cos((p.y + 0.25) * TAU * 2.0) + 0.006 * sin(p.x * 9.0 + p.y * 5.0), p.y),
			func(_u: float, v: float, _p: Vector3) -> Color: return SOIL_COLOR.lightened(0.05) if roundi(v * rows) % 2 == 0 else SOIL_COLOR.darkened(0.08), false, false)
	var wood := [Color("c39a68"), Color("b98d5b"), Color("caa473")]
	for i in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		var out := (b - a).normalized().rotated(-PI * 0.5)
		m.part(3 + i, "lay")
		HomeKit.plank(m, Vector3(a.x, 0.135, a.y), Vector3(b.x, 0.135, b.y), 0.25, 0.05, m.vary(wood[i % 3], 0.03), Vector3(out.x, 0, out.y))
	for i in points.size():
		var at: Vector2 = points[i]
		m.part(9 + i / 2, "post")
		HomeKit.turned(m, Vector3(at.x, 0, at.y), [[0.0, 0.062], [0.25, 0.060], [0.275, 0.070], [0.295, 0.060], [0.305, 0.0]], HomeKit.DARK_WOOD.lightened(0.12), 10)


## An old wheelbarrow with one more job in it.
static func _barrow(m: MeshKit) -> void:
	var paint: Color = PAINT.barrow
	var worn := HomeKit.WOOD
	m.part(1, "set")  # The wheel, leaning in under the front.
	for z: float in [-0.045, 0.045]:
		m.surf(20, 1, func(u: float, v: float) -> Vector3: return Vector3(-0.765 + cos(u * TAU) * 0.19 * v, 0.225 + sin(u * TAU) * 0.19 * v, z * (1.4 - 0.4 * v)), func(_u: float, v: float, _p: Vector3) -> Color: return HomeKit.DARK_STONE if v < 0.5 else HomeKit.STONE, false, true)
	m.surf(20, 6, func(u: float, v: float) -> Vector3:
		var r := 0.19 + 0.035 * cos(v * TAU)
		return Vector3(-0.765 + cos(u * TAU) * r, 0.225 + sin(u * TAU) * r, 0.062 * sin(v * TAU)), HomeKit.STONE, true)
	m.ball(Vector3(-0.765, 0.225, 0), Vector3(0.06, 0.06, 0.10), HomeKit.IRON, 9, 6)
	for z: float in [-1.0, 1.0]:  # A long handle each side, from the wheel to the hands.
		m.part(2, "lay")
		m.tube([Vector3(-0.81, 0.225, z * 0.12), Vector3(-0.27, 0.25, z * 0.27), Vector3(0.52, 0.36, z * 0.33), Vector3(0.96, 0.54, z * 0.34)], [0.034, 0.040, 0.038, 0.034], worn, 7, 10)
		m.tube([Vector3(0.84, 0.49, z * 0.34), Vector3(0.985, 0.55, z * 0.34)], [0.046, 0.046], HomeKit.ROPE, 7, 1)
		m.part(3, "post")
		m.stick(Vector3(0.62, 0.36, z * 0.31), Vector3(0.68, 0.0, z * 0.35), 0.040, worn, 7)
	m.part(4, "set")
	_tub(m, Vector3(0.05, 0, 0), [[0.27, 0.0, 0.0, paint.darkened(0.2)], [0.27, 0.55, 0.24, paint.darkened(0.2)], [0.30, 0.61, 0.28, paint], [0.42, 0.74, 0.37, paint], [0.535, 0.835, 0.445, paint],
		[0.545, 0.85, 0.455, Color("e9dcbc")], [0.575, 0.84, 0.45, Color("e9dcbc")], [0.575, 0.80, 0.41, Color("e9dcbc")], [0.47, 0.76, 0.375, SOIL_COLOR], [0.48, 0.0, 0.0, SOIL_COLOR]], 5.0, 32)
	m.part(5, "hang")
	for p: Vector3 in [Vector3(-0.42, 0.40, 0.375), Vector3(0.42, 0.40, 0.375), Vector3(-0.42, 0.40, -0.375), Vector3(0.42, 0.40, -0.375)]:
		m.ball(p, Vector3(0.028, 0.028, 0.02), HomeKit.BRASS, 7, 4)
	_tufts(m, Vector3(0.80, 0.0, 0.36), 5, 0.15, MOSS)


## Stones set round in two courses, no two alike.
static func _stone_planter(m: MeshKit) -> void:
	m.part(1, "dig")
	_tub(m, Vector3.ZERO, [[0.0, 0.91, 0.91, HomeKit.DARK_STONE.darkened(0.25)], [0.36, 0.88, 0.88, HomeKit.DARK_STONE.darkened(0.25)], [0.385, 0.84, 0.84, SOIL_COLOR], [0.375, 0.52, 0.52, SOIL_COLOR.lightened(0.05)], [0.385, 0.0, 0.0, SOIL_COLOR]], 2.0, 28)
	var hues := [Color("c4bcac"), Color("a9a49b"), Color("cfb79a"), Color("b4b7ae"), Color("bfa58c")]
	for course in 2:
		var count := 12 if course == 0 else 11
		for i in count:
			m.part(2 + course * 2 + int(i >= count / 2), "set")
			var a := (i + 0.5 * course + m.rng.randf_range(-0.06, 0.06)) * TAU / count
			var spin := Basis(Vector3.UP, -a)
			var tall := m.rng.randf_range(0.125, 0.145) if course == 0 else m.rng.randf_range(0.10, 0.125)
			var long := PI / count * 0.91
			var at := spin * Vector3(0.868 if course == 0 else 0.855, 0.12 if course == 0 else 0.35, 0)
			var hue: Color = m.vary(hues[(i * 3 + course * 2) % 5], 0.03)
			m.xf = Transform3D(spin, at)
			m.surf(10, 6, func(u: float, v: float) -> Vector3:
				var b := v * PI
				var c := cos(u * TAU)
				var s := sin(u * TAU)
				var k := pow(pow(absf(c), 3.2) + pow(absf(s), 3.2), -1.0 / 3.2)
				var out := pow(sin(b), 0.55)
				return Vector3(c * k * out * 0.13, cos(b) * tall, s * k * out * long * 1.0), hue, true)
			m.xf = Transform3D.IDENTITY
	m.part(6, "hang")
	for a: float in [0.55, 1.9, 2.4, 4.4]:
		m.ball(Vector3(cos(a) * 0.92, 0.235, sin(a) * 0.92), Vector3(0.07, 0.04, 0.07), m.vary(MOSS, 0.04), 7, 4)
	for a: float in [0.95, 2.75, 5.2]:
		_tufts(m, Vector3(cos(a) * 0.94, 0.0, sin(a) * 0.94), 5, 0.15, MOSS)


## A cold frame: stones below, painted boards above, lower at the front so that the sun gets in.
static func _glasshouse_frame(m: MeshKit) -> void:
	var paint: Color = PAINT.glasshouse_frame
	for i in 10:
		m.part(1 + i / 4, "set")
		var side := -1.0 if i < 5 else 1.0
		m.ball(Vector3((i % 5 - 2) * 0.39, 0.065, side * 0.37), Vector3(0.215, 0.095, 0.125), m.vary([HomeKit.STONE, Color("c9b9a0"), HomeKit.DARK_STONE.lightened(0.08)][i % 3], 0.03), 10, 6, 0.04)
	m.part(4, "lay")
	var dark := paint.darkened(0.12)
	_tub(m, Vector3.ZERO, [[0.10, 0.98, 0.435, dark], [0.135, 1.0, 0.445, dark], [0.60, 1.0, 0.445, paint, 1], [0.62, 0.985, 0.435, paint.lightened(0.18), 1], [0.62, 0.935, 0.385, paint.lightened(0.18), 1],
		[0.60, 0.925, 0.375, dark, 1], [0.245, 0.92, 0.37, SOIL_COLOR], [0.25, 0.0, 0.0, SOIL_COLOR]], 9.0, 36, 0.27)
	m.part(5, "hang")
	for x: float in [-0.62, 0.62]:
		m.ball(Vector3(x, 0.60, -0.45), Vector3(0.055, 0.03, 0.03), HomeKit.BRASS, 8, 5)
	m.ball(Vector3(0.0, 0.245, 0.458), Vector3(0.075, 0.035, 0.018), HomeKit.CREAM, 9, 5)


## Its lid, shut: four panes, seen by the light that slides over them.
static func _glasshouse_frame__lid(m: MeshKit) -> void:
	var paint: Color = PAINT.glasshouse_frame.lightened(0.12)
	var at := func(x: float, z: float, up := 0.0) -> Vector3: return Vector3(x, 0.625 - 0.27 * (z + 0.43) + up, z)
	m.part(6, "lay")
	for x: float in [-0.98, -0.49, 0.0, 0.49, 0.98]:
		var wide := 0.042 if absf(x) > 0.9 else 0.026
		m.tube([at.call(x, -0.44), at.call(x, 0.47)], [wide, wide], paint, 7, 1)
	for z: float in [-0.43, 0.47]:
		m.tube([at.call(-1.0, z), at.call(1.0, z)], [0.044, 0.044], paint, 7, 1)
	m.part(7, "light")
	m.glow = 0.25
	for i in 4:
		var x := -0.735 + i * 0.49
		for each: Array in [[-0.10, 0.030], [0.02, 0.014]]:
			var a: Vector3 = at.call(x + each[0] - 0.09, 0.30, 0.006)
			var b: Vector3 = at.call(x + each[0] + 0.12, -0.28, 0.006)
			var w := Vector3(each[1], 0, 0)
			m.quad(a - w, a + w, b + w, b - w, Color("e6f6f4"), (a + b) * 0.5 - Vector3(0, 1, 0))
			m.quad(a - w, a + w, b + w, b - w, Color("cfe8e6"), (a + b) * 0.5 + Vector3(0, 1, 0))
	m.glow = 0.0
	m.part(8, "hang")
	m.ball(at.call(0.0, 0.52), Vector3(0.05, 0.035, 0.03), HomeKit.BRASS, 8, 6)


# --- Water --------------------------------------------------------------------------------------------------------------


## A barrel of rain on three stones, with a dipper over the side.
static func _rain_barrel(m: MeshKit) -> void:
	for i in 5:
		m.part(1, "set")
		var a := i * TAU / 5.0 + 0.3
		m.ball(Vector3(cos(a) * 0.25, 0.05, sin(a) * 0.25), Vector3(0.165, 0.075, 0.145), m.vary(HomeKit.STONE, 0.05), 9, 5, 0.05)
	var staves := [Color("b08a5f"), Color("9c7750"), Color("bb966a")]
	m.part(2, "shape")
	m.stuff = "wood"
	m.surf(33, 11, func(u: float, v: float) -> Vector3:
		var i := roundi(v * 11)
		var r: float = [0.0, 0.29, 0.305, 0.355, 0.385, 0.385, 0.355, 0.325, 0.325, 0.29, 0.285, 0.0][i]
		var y: float = [0.10, 0.10, 0.115, 0.26, 0.43, 0.60, 0.78, 0.92, 0.935, 0.935, 0.845, 0.845][i]
		var seam := 1.0 - 0.022 * float(roundi(u * 33.0) % 3 == 0)
		return Vector3(cos(u * TAU) * r * seam, y, sin(u * TAU) * r * seam), func(u: float, v: float, _p: Vector3) -> Color:
			var i := roundi(v * 11)
			if i >= 10:
				return Color("6fb7c9") if i == 11 else Color("4f97ad")
			var k := roundi(u * 33.0)
			return (staves[(k / 3) % 3] as Color).darkened(0.22 if k % 3 == 0 else 0.0).lightened(0.14 if i in [8, 9] else 0.0), true)
	m.stuff = ""
	m.part(3, "rope")
	for y: float in [0.25, 0.77]:
		_hoop(m, Vector3(0, y, 0), 0.362 if y < 0.5 else 0.365, 0.016, 0.036, HomeKit.IRON.lightened(0.08), 20)
	m.part(4, "hang")
	m.ball(Vector3(-0.10, 0.856, 0.05), Vector3(0.095, 0.010, 0.085), Color("6fa858"), 10, 4)
	m.ball(Vector3(-0.02, 0.856, -0.10), Vector3(0.06, 0.010, 0.055), Color("8bbd62"), 9, 4)
	# The dipper: a cup on a long handle that hooks over the rim.
	var tin: Color = PAINT.rain_barrel
	m.tube([Vector3(0.16, 0.90, 0.22), Vector3(0.20, 0.985, 0.28), Vector3(0.245, 0.93, 0.345), Vector3(0.26, 0.74, 0.375), Vector3(0.262, 0.62, 0.385)], [0.017, 0.017, 0.017, 0.017, 0.018], tin, 6, 12)
	HomeKit.turned(m, Vector3(0.275, 0.45, 0.412), [[0.0, 0.0], [0.0, 0.062], [0.02, 0.076], [0.15, 0.087], [0.165, 0.087], [0.155, 0.076], [0.05, 0.066], [0.04, 0.0]], tin, 12)


## A shallow scalloped bowl on a turned foot.
static func _bird_bath(m: MeshKit) -> void:
	var glaze: Color = PAINT.bird_bath
	var clay := Color("cdbfa6")
	m.part(1, "set")
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.255], [0.045, 0.265], [0.085, 0.235], [0.10, 0.17], [0.16, 0.115]], clay.darkened(0.06), 18)
	m.part(2, "shape")
	HomeKit.turned(m, Vector3.ZERO, [[0.14, 0.125], [0.20, 0.10], [0.32, 0.088], [0.42, 0.105], [0.47, 0.135], [0.50, 0.10], [0.58, 0.11], [0.64, 0.16]], func(_u: float, v: float, _p: Vector3) -> Color: return glaze if absf(v - 0.57) < 0.08 else clay, 18)
	m.part(3, "shape")
	m.surf(40, 10, func(u: float, v: float) -> Vector3:
		var i := roundi(v * 10)
		var r: float = [0.10, 0.20, 0.34, 0.42, 0.445, 0.435, 0.40, 0.36, 0.34, 0.33, 0.0][i]
		var y: float = [0.61, 0.62, 0.69, 0.775, 0.825, 0.845, 0.835, 0.79, 0.77, WATER_AT, WATER_AT][i]
		var wave := 1.0 + 0.030 * cos(u * TAU * 10.0) * smoothstep(1.0, 4.0, float(i)) * float(i < 8)
		return Vector3(cos(u * TAU) * r * wave, y + (0.010 * cos(u * TAU * 10.0) if i in [4, 5, 6] else 0.0), sin(u * TAU) * r * wave), func(u: float, v: float, _p: Vector3) -> Color:
			var i := roundi(v * 10)
			if i >= 9:
				return Color("8fd0da") if i == 10 else Color("5fb0c0")
			if i in [3, 4, 5]:
				return glaze.lightened(0.10 if i == 5 else 0.0)
			return glaze.darkened(0.12) if i in [6, 7, 8] else clay, true)
	m.part(4, "hang")  # Somewhere for small feet.
	m.ball(Vector3(-0.13, 0.765, -0.08), Vector3(0.105, 0.045, 0.085), Color("d8cbb4"), 10, 5, 0.04)
	m.ball(Vector3(-0.02, 0.76, -0.15), Vector3(0.06, 0.032, 0.05), Color("b9b2a6"), 8, 5)
	_tufts(m, Vector3(0.20, 0.0, 0.16), 5, 0.13, MOSS)


# --- Flowers ------------------------------------------------------------------------------------------------------------


## An arch of bent wood with laths across it.
static func _trellis(m: MeshKit) -> void:
	var wood := Color("c9a87c")
	m.part(1, "set")
	m.ball(Vector3(0, 0.0, 0), Vector3(0.44, 0.09, 0.22), SOIL_COLOR, 16, 5, 0.05)
	var frame := func(t: float) -> Vector3:
		if t < 0.36:
			return Vector3(-0.40, t / 0.36 * 1.06, 0)
		if t > 0.64:
			return Vector3(0.40, (1.0 - t) / 0.36 * 1.06, 0)
		var a := (t - 0.36) / 0.28 * PI
		return Vector3(-0.40 * cos(a), 1.06 + 0.42 * sin(a), 0)
	m.part(2, "post")
	m.tube(range(21).map(func(i: int) -> Vector3: return frame.call(i / 20.0)), range(21).map(func(_i: int) -> float: return 0.040), wood, 8, 30)
	m.part(3, "lay")
	for x: float in [-0.135, 0.135]:
		m.tube([Vector3(x, 0.02, 0.0), Vector3(x, 1.44, 0.0)], [0.022, 0.022], m.vary(wood, 0.03), 6, 1)
	var rows := [0.34, 0.64, 0.94, 1.22]
	for i in 4:
		var half: float = 0.43 if rows[i] < 1.06 else 0.375
		m.part(4 + i / 2, "lay")
		m.tube([Vector3(-half, rows[i], 0.030), Vector3(half, rows[i] + m.rng.randf_range(-0.012, 0.012), 0.030)], [0.022, 0.022], m.vary(wood, 0.04), 6, 1)
	m.part(6, "hang")
	for y: float in [0.34, 0.94]:
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(s * 0.40, y, 0.012), Vector3(0.056, 0.042, 0.056), HomeKit.ROPE, 8, 5)


## Steps for flowers, with a jar waiting in each place.
static func _flower_stand(m: MeshKit) -> void:
	var paint: Color = PAINT.flower_stand
	var tops := [[0.18, 0.31, 0.50], [0.42, 0.03, 0.47], [0.68, -0.25, 0.44]]
	for s: float in [-1.0, 1.0]:
		m.part(1, "post")
		m.tube([Vector3(s * 0.40, 0.0, 0.42), Vector3(s * 0.38, 0.40, 0.06), Vector3(s * 0.36, 0.66, -0.24)], [0.036, 0.034, 0.032], HomeKit.WOOD, 7, 8)
		m.tube([Vector3(s * 0.38, 0.0, -0.40), Vector3(s * 0.36, 0.67, -0.30)], [0.036, 0.032], HomeKit.WOOD, 7, 2)
		m.stick(Vector3(s * 0.39, 0.17, 0.30), Vector3(s * 0.375, 0.17, -0.37), 0.026, HomeKit.WOOD, 6)
	for i in 3:
		m.part(2 + i, "lay")
		_tub(m, Vector3(0, tops[i][0], tops[i][1]), [[-0.030, 0.0, 0.0, paint.darkened(0.15)], [-0.030, tops[i][2] - 0.02, 0.135, paint.darkened(0.15)], [-0.012, tops[i][2], 0.15, paint], [0.012, tops[i][2], 0.15, paint], [0.022, tops[i][2] - 0.015, 0.138, paint.lightened(0.10)], [0.022, 0.0, 0.0, paint.lightened(0.05)]], 5.0, 24)
	var glazes := [Color("d9694a"), Color("4f96a0"), Color("e9b44c"), Color("6f9a5f"), Color("8a5a78")]
	for i in 5:
		m.part(5 + i / 2, "hang")
		var at: Vector3 = JARS[i] - Vector3(0, 0.160, 0)
		HomeKit.turned(m, at, [[0.0, 0.0], [0.0, 0.062], [0.025, 0.088], [0.085, 0.100], [0.130, 0.072], [0.150, 0.070], [0.160, 0.082], [0.155, 0.060], [0.11, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("4a3d3a") if v > 0.95 else (HomeKit.CREAM if v > 0.55 else glazes[i]), 13)


## One flower at `at`, looking along `out`, `size` across its half.
static func bloom(m: MeshKit, id: String, at: Vector3, out: Vector3, size: float, small := false) -> void:
	var about: Array = BLOOMS.get(id, BLOOMS.pigface)
	var side := out.cross(Vector3(0.1, 0.2, 0.97) if absf(out.z) < 0.9 else Vector3(1, 0.1, 0)).normalized()
	var was := m.xf
	m.xf = was * Transform3D(Basis(side, out.normalized(), side.cross(out).normalized()).orthonormalized(), at)
	var color: Color = m.vary(about[1], 0.03)
	var heart: Color = about[2]
	var petals := int(about[3])
	match about[0]:
		"daisy":
			m.surf(petals * 3, 2, func(u: float, v: float) -> Vector3:
				var k := v * (0.62 + 0.38 * pow(absf(cos(u * PI * petals)), 0.6))
				return Vector3(cos(u * TAU) * k, 0.10 + 0.26 * v * v, sin(u * TAU) * k) * size, func(_u: float, v: float, _p: Vector3) -> Color: return color.lightened(0.16 * v) if v > 0.2 else heart, true, false)
			m.ball(Vector3(0, 0.16, 0) * size, Vector3(0.33, 0.20, 0.33) * size, heart, 8, 5)
		"trumpet":
			m.surf(petals * 4, 3, func(u: float, v: float) -> Vector3:
				var k: float = [0.05, 0.22, 0.72, 1.0][roundi(v * 3)] * (1.0 + 0.10 * cos(u * TAU * petals) * v)
				return Vector3(cos(u * TAU) * k, [-0.35, 0.18, 0.46, 0.44][roundi(v * 3)], sin(u * TAU) * k) * size, func(u: float, v: float, _p: Vector3) -> Color:
					return heart if v < 0.5 else (color.lerp(heart, 0.45) if v < 0.9 and roundi(u * petals * 4) % 4 == 0 else color), true, false)
			m.surf(petals * 2, 2, func(u: float, v: float) -> Vector3:
				var k: float = [0.09, 0.26, 0.78][roundi(v * 2)]
				return Vector3(cos(u * TAU) * k, [-0.42, 0.10, 0.40][roundi(v * 2)], sin(u * TAU) * k) * size, color.darkened(0.16), true, true)
		"torch":
			for ring in 2 if not small else 1:
				m.surf(petals * 3, 2, func(u: float, v: float) -> Vector3:
					var k := (0.18 + v * (0.70 - 0.20 * ring)) * (0.70 + 0.30 * absf(cos(u * PI * petals)))
					return Vector3(cos(u * TAU) * k, 0.02 + ring * 0.22 + v * (0.20 + 0.14 * ring), sin(u * TAU) * k) * size, func(_u: float, v: float, _p: Vector3) -> Color: return color if v < 0.8 else heart, true, false)
			m.ball(Vector3(0, 0.45, 0) * size, Vector3(0.40, 0.55, 0.40) * size, func(_u: float, v: float, _p: Vector3) -> Color: return color.lerp(heart, 0.5 * float(roundi(v * 7) % 2)), 9, 7)
		"sprig":
			for i in 3 if small else 5:
				var a := i * 2.4
				var p := Vector3(cos(a) * 0.55, 0.12 + 0.16 * (i % 3), sin(a) * 0.55) * float(i > 0) + Vector3(0, 0.35, 0) * float(i == 0)
				m.surf(10, 1, func(u: float, v: float) -> Vector3:
					var k := v * 0.46 * (0.6 + 0.4 * absf(cos(u * PI * 5.0)))
					return (p + Vector3(cos(u * TAU) * k, 0.10 * v, sin(u * TAU) * k)) * size, color, true, false)
				m.ball((p + Vector3(0, 0.05, 0)) * size, 0.11 * size, heart, 5, 4)
		"cone":
			m.ball(Vector3(0, 0.75, 0) * size, Vector3(0.52, 0.95, 0.52) * size, func(u: float, v: float, _p: Vector3) -> Color:
				return color if (roundi(u * 12) + roundi(v * 9)) % 2 else heart, 12, 9, 0.05)
		"spike":
			m.tube([Vector3(0, -0.2, 0) * size, Vector3(0, 1.0, 0) * size, Vector3(0, 2.1, 0) * size], [0.24 * size, 0.27 * size, 0.10 * size], func(u: float, v: float, _p: Vector3) -> Color:
				return color if (roundi(u * 8) + roundi(v * 10)) % 2 else heart, 8, 8)
	m.xf = was


static var _drawn := {}


static func _once(key: String, draw: Callable) -> Mesh:
	if not _drawn.has(key):
		var m := MeshKit.new(hash(key) % 1000)
		draw.call(m)
		_drawn[key] = m.mesh()
	return _drawn[key]


## Three of a flower and some leaves, coming out of a jar at its own middle.
static func bunch(id: String) -> Mesh:
	return _once("bunch:" + id, func(m: MeshKit) -> void:
		var leaf := Color("6d9c50")
		for i in 5:
			var a := i * TAU / 5.0 + 0.5
			m.blade(Vector3(0, -0.03, 0), Vector3(cos(a) * 0.10, 0.11, sin(a) * 0.10), 0.036, leaf.darkened(0.1), leaf.lightened(0.18), 0.3, 0.01)
		var tall: bool = BLOOMS[id][0] in ["cone", "spike", "torch"]
		var heads := [Vector3(-0.100, 0.11, 0.045), Vector3(0.105, 0.13, 0.035), Vector3(0.0, 0.215, -0.03)]
		for p: Vector3 in heads:
			m.tube([Vector3(0, -0.04, 0), Vector3(p.x * 0.5, p.y * 0.6, p.z * 0.5), p], [0.010, 0.010, 0.009], leaf, 5, 4)
			var out := Vector3(p.x * (1.5 if tall else 3.0), 0.22 if tall else 0.13, p.z * 1.2 + (0.03 if tall else 0.11)).normalized()
			bloom(m, id, p, out, 0.078 if BLOOMS[id][0] == "spike" else (0.110 if tall else 0.122), true))


## A vine all over the trellis, in flower with `id`, or only getting started if that is "".
static func vine(id: String) -> Mesh:
	return _once("vine:" + id, func(m: MeshKit) -> void:
		var leaf := Color("5f9450")
		var full := id != ""
		for s: float in [-1.0, 1.0]:
			var path := []
			for i in 11 if full else 5:
				var t := i / 10.0
				path.append(Vector3(s * (0.36 * cos(t * 7.5) * (1.0 - 0.45 * maxf(0.0, t - 0.6))), 0.03 + t * 1.40, 0.045 * (1.0 if i % 2 else -0.6)))
			m.tube(path, path.map(func(p: Vector3) -> float: return 0.020 - 0.008 * p.y), leaf.darkened(0.18), 5, path.size() * 2)
		for i in 74 if full else 14:
			var t := (i + 0.5) / 74.0
			var y := 0.06 + 1.40 * t
			var half := 0.40 if y < 1.06 else 0.40 * sqrt(maxf(0.0, 1.0 - pow((y - 1.06) / 0.44, 2.0)))
			var x := half * sin(i * 2.4)
			var front := 1.0 if i % 3 else -1.0
			m.blade(Vector3(x, y, front * 0.035), Vector3(0.10 * sin(i * 1.7), -0.03 + 0.09 * cos(i * 1.1), front * 0.095) * 1.15, 0.080, m.vary(leaf, 0.04), m.vary(Color("9cc56a"), 0.04), 0.1, 0.012)
		if not full:
			return
		var tall: bool = BLOOMS[id][0] in ["cone", "spike", "torch"]
		for i in 15:
			var y := 0.24 + 1.20 * (i + 0.3) / 15.0
			var half := 0.37 if y < 1.06 else 0.37 * sqrt(maxf(0.0, 1.0 - pow((y - 1.06) / 0.44, 2.0)))
			var front := -1.0 if i % 5 == 3 else 1.0
			var x := half * sin(i * 2.4 + 0.6)
			bloom(m, id, Vector3(x, y, front * 0.085), Vector3(x * 0.8, 0.9 if tall else 0.35, front * 0.95).normalized(), {"spike": 0.080, "cone": 0.105, "torch": 0.135}.get(BLOOMS[id][0], 0.118), true))


# --- The scarecrow -----------------------------------------------------------------------------------------------------


## Sacking stuffed with straw. Built to a person's measure, so that a person's clothes fit.
static func _scarecrow(m: MeshKit) -> void:
	var up := Vector3(0, RAISED, 0)
	m.part(1, "post")
	m.ball(Vector3(0, 0.0, 0), Vector3(0.22, 0.07, 0.20), SOIL_COLOR, 12, 5, 0.05)
	m.stick(Vector3(0.0, 0, 0), Vector3(0, 0.95, 0), 0.050, HomeKit.WOOD, 8)
	m.part(2, "lay")
	m.tube([Vector3(-0.47, 1.045, 0), Vector3(0, 1.030, -0.01), Vector3(0.47, 1.045, 0)], [0.030, 0.036, 0.030], HomeKit.WOOD, 7, 4)
	m.part(3, "drape")  # The body.
	m.stuff = "cloth"
	var body := func(u: float, v: float) -> Vector3:
		var i := roundi(v * 7)
		var r: float = [0.13, 0.155, 0.185, 0.215, 0.235, 0.245, 0.225, 0.0][i]
		var y: float = [0.985, 0.96, 0.88, 0.76, 0.66, 0.56, 0.50, 0.50][i]
		return up + Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r * 0.86)
	m.surf(16, 7, body, SACK, true)
	for s: float in [-1.0, 1.0]:  # Sleeves of the same, along the bar.
		m.tube([Vector3(s * 0.10, 1.035, 0), Vector3(s * 0.26, 1.045, 0), Vector3(s * 0.39, 1.045, 0)], [0.070, 0.062, 0.058], SACK, 9, 4)
	m.stuff = "straw"
	m.part(4, "hang")
	for s: float in [-1.0, 1.0]:  # Straw for hands, and where legs would be.
		for i in 7:
			var a := i * TAU / 7.0
			m.blade(Vector3(s * 0.365, 1.045, 0), Vector3(s * 0.12, 0.055 * sin(a) - 0.015, 0.055 * cos(a)), 0.026, STRAW.darkened(0.12), m.vary(STRAW.lightened(0.10), 0.05), 0.1, 0.0)
			m.blade(Vector3(s * 0.38, 1.045, 0), Vector3(s * 0.10, 0.04 * sin(a + 0.4), 0.04 * cos(a + 0.4)), -0.026, STRAW.darkened(0.12), m.vary(STRAW, 0.05), 0.1, 0.0)
	for i in 16:
		var a := i * TAU / 16.0
		m.blade(up + Vector3(cos(a) * 0.17, 0.515, sin(a) * 0.15), Vector3(cos(a) * 0.05, -0.17 - 0.03 * (i % 3), sin(a) * 0.05), 0.040, STRAW.darkened(0.10), m.vary(STRAW.lightened(0.10), 0.05), 0.1, 0.0)
	m.stuff = ""
	m.part(5, "hang")  # The head: a sack tied at the neck.
	m.glow = -2.62
	m.ball(up + Vector3(0, 1.235, 0), Vector3(0.295, 0.275, 0.270), SACK.lightened(0.14), 17, 11, 0.012)
	for s: float in [-1.0, 1.0]:
		m.ball(up + Vector3(s * 0.105, 1.265, 0.252), Vector3(0.048, 0.050, 0.022), Color("4a3a40"), 10, 6)
		m.ball(up + Vector3(s * 0.105 + 0.012, 1.278, 0.274), Vector3(0.012, 0.012, 0.006), HomeKit.CREAM, 5, 4)
		m.ball(up + Vector3(s * 0.185, 1.185, 0.200), Vector3(0.052, 0.034, 0.020), Color("e08a68"), 8, 5)
	var smile := range(7).map(func(i: int) -> Vector3:
		var t := (i - 3) / 3.0
		return up + Vector3(t * 0.115, 1.130 + 0.032 * t * t, 0.262 - 0.028 * t * t))
	m.tube(smile, smile.map(func(_p: Vector3) -> float: return 0.009), Color("7a4438"), 5, 10)
	for i: int in [1, 3, 5]:
		m.stick(smile[i] + Vector3(0, -0.024, 0.004), smile[i] + Vector3(0, 0.024, 0.004), 0.007, Color("7a4438"), 4)
	m.glow = 0.0
	HomeKit.binding(m, up + Vector3(0, 0.975, 0), 0.155, 0.050, 2)
	m.stuff = "straw"
	m.part(6, "hang")
	for i in 18:  # Hair. It has opinions.
		var a := i * 2.4
		var r := 0.030 * sqrt(float(i))
		m.blade(up + Vector3(cos(a) * r, 1.500 - r * r * 1.4, sin(a) * r - 0.02), Vector3(cos(a) * (0.09 + r), 0.10 - 0.55 * r, sin(a) * (0.09 + r)) * 1.05, 0.034, STRAW.darkened(0.14), m.vary(STRAW.lightened(0.08), 0.06), 0.3, 0.0)
	for i in 9:
		var a := i * TAU / 9.0
		m.blade(up + Vector3(cos(a) * 0.12, 0.985, sin(a) * 0.105), Vector3(cos(a) * 0.12, -0.045, sin(a) * 0.12), 0.032, STRAW.darkened(0.1), m.vary(STRAW, 0.05), 0.2, 0.0)
	m.stuff = "cloth"
	m.part(7, "drape")  # One mended place.
	m.surf(3, 3, func(u: float, v: float) -> Vector3:
		var a := lerpf(1.05, 1.62, u)
		var r := lerpf(0.215, 0.243, v) + 0.008
		return up + Vector3(cos(a) * r, lerpf(0.76, 0.62, v), sin(a) * r * 0.86), PAINT.scarecrow, false, false)
	m.stuff = ""


## What it wears, drawn as on a person: the clothes without whoever is in them, with the arms out along the bar.
static func dressed(worn: Dictionary) -> Mesh:
	var key := "dressed:" + str(worn)
	if _drawn.has(key):
		return _drawn[key]
	var parts := []
	var places := []
	if worn.has("body"):
		parts.append(_empty(ClothesModels.torso(worn.body.id, worn.body.dye), 1.035))
		places.append(Transform3D())
		if ClothesModels.limbs(worn.body.id)[0] != ClothesModels.SKIN:
			for s: float in [-1.0, 1.0]:
				parts.append(_empty(ClothesModels.arm(worn.body.id, worn.body.dye, s), INF))
				# An arm hangs down and a little out. Here it lies along the bar.
				places.append(Transform3D(Basis(Vector3.BACK, s * 1.32).scaled(Vector3(0.74, 1.0, 1.0)), Vector3(s * 0.165, 0.915, 0.0)))
	if worn.has("neck"):
		parts.append(ClothesModels.neck(worn.neck.id, worn.neck.dye))
		places.append(Transform3D())
	if worn.has("head"):
		parts.append(ClothesModels.hat(worn.head.id, worn.head.dye))
		places.append(Transform3D(Basis(Vector3.BACK, 0.09).scaled(Vector3.ONE * 0.97), ClothesModels.HAT_BRIM + Vector3(0, -0.02, 0)))
	for i in parts.size():
		parts[i] = _moved(parts[i], Transform3D(Basis(), Vector3(0, RAISED, 0)) * places[i])
	_drawn[key] = ClothesModels.joined(parts)
	return _drawn[key]


## A garment without the person: no skin, no hair, and nothing above the collar.
static func _empty(mesh: Mesh, collar: float) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var g: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var from: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for i in range(0, from.size(), 3):
		var one := from[i]
		var head: bool = g[one].y < -2.0  # Only faces are drawn like that.
		var bare := false
		for skin: Color in [ClothesModels.SKIN]:
			bare = bare or Vector3(c[one].r - skin.r, c[one].g - skin.g, c[one].b - skin.b).length() < 0.03
		if not head and not bare and p[one].y < collar:
			keep.append_array([from[i], from[i + 1], from[i + 2]])
	return MeshKit._only(a, keep)


static func _moved(mesh: Mesh, by: Transform3D) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	a[Mesh.ARRAY_VERTEX] = by * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in n.size():
		n[i] = (by.basis * n[i]).normalized()
	a[Mesh.ARRAY_NORMAL] = n
	return Better.build(a, {})


# --- Bees ---------------------------------------------------------------------------------------------------------------


## A straw skep on a stand, the way hives were before anybody made them square.
static func _beehive(m: MeshKit) -> void:
	for i in 4:
		m.part(1, "post")
		var x := -1.0 if i % 2 else 1.0
		var z := -1.0 if i < 2 else 1.0
		m.stick(Vector3(x * 0.29, 0, z * 0.25), Vector3(x * 0.24, 0.36, z * 0.19), 0.036, HomeKit.WOOD, 7)
	m.part(2, "lay")
	_tub(m, Vector3(0, 0, 0.05), [[0.345, 0.0, 0.0, HomeKit.WOOD.darkened(0.15)], [0.345, 0.41, 0.37, HomeKit.WOOD.darkened(0.15)], [0.365, 0.43, 0.39, HomeKit.PALE_WOOD], [0.395, 0.43, 0.39, HomeKit.PALE_WOOD], [0.408, 0.415, 0.375, HomeKit.PALE_WOOD.lightened(0.08)], [0.408, 0.0, 0.0, HomeKit.PALE_WOOD]], 3.0, 20)
	var coils := 8
	m.stuff = "straw"
	m.part(3, "rope")
	m.surf(20, coils * 3, func(u: float, v: float) -> Vector3:
		var t := v * coils
		var k := fposmod(t, 1.0)
		var a := v * PI * 0.5
		var r := 0.315 * pow(cos(a), 0.62) * (1.0 + 0.10 * (1.0 - v)) + 0.024 * sin(k * PI)
		return Vector3(cos(u * TAU) * maxf(r * (1.0 if v < 1.0 else 0.0), 0.0), 0.41 + 0.60 * sin(a) * 0.98, sin(u * TAU) * maxf(r * (1.0 if v < 1.0 else 0.0), 0.0)),
		func(u: float, v: float, _p: Vector3) -> Color:
			var row := roundi(v * coils * 3)
			if row % 3 == 0:
				return STRAW.darkened(0.30)
			return STRAW.darkened(0.12) if (roundi(u * 20) + row / 3) % 4 == 0 else STRAW.lightened(0.06 * float(row % 3 == 1)), true)
	m.part(4, "hang")
	_hoop(m, Vector3(0, 1.015, 0), 0.040, 0.020, 0.030, STRAW.darkened(0.12), 12)
	m.stuff = ""
	# The door, with its sill.
	m.xf = Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, 0.505, 0.325))
	m.ball(Vector3.ZERO, Vector3(0.080, 0.078, 0.040), Color("3f2a22"), 14, 7)
	m.surf(16, 6, func(u: float, v: float) -> Vector3:
		var a := v * TAU
		return Vector3(cos(u * TAU) * (0.086 + 0.022 * cos(a)), sin(u * TAU) * (0.084 + 0.022 * cos(a)), 0.016 + 0.022 * sin(a)), STRAW.darkened(0.16), true)
	m.xf = Transform3D.IDENTITY
	m.part(5, "rope")
	m.surf(20, 5, func(u: float, v: float) -> Vector3:
		var a := v * TAU
		var r := 0.318 + 0.026 * cos(a)
		return Vector3(cos(u * TAU) * r, 0.735 + 0.040 * sin(a), sin(u * TAU) * r), PAINT.beehive, true)


## Four posts and rails of driftwood, open in front, with a little litter on the ground in it.
static func _leaf_heap(m: MeshKit) -> void:
	for i in 4:
		m.part(1, "post")
		var x := -1.0 if i % 2 else 1.0
		var back := i < 2
		m.stick(Vector3(x * 0.42, 0, -0.38 if back else 0.36), Vector3(x * 0.435, 0.70 if back else 0.56, -0.40 if back else 0.37), 0.040, m.vary(HomeKit.WOOD, 0.06), 7)
	m.part(2, "lay")
	for y: float in [0.13, 0.30, 0.47]:
		m.stick(Vector3(-0.47, y, -0.39), Vector3(0.47, y + 0.03, -0.39), 0.050, m.vary(HomeKit.PALE_WOOD, 0.08), 7)
		for x: float in [-1.0, 1.0]:
			m.stick(Vector3(x * 0.425, y + 0.01, -0.44), Vector3(x * 0.425, y - 0.02, 0.41), 0.046, m.vary(HomeKit.PALE_WOOD, 0.08), 7)
	m.stick(Vector3(-0.47, 0.07, 0.36), Vector3(0.47, 0.08, 0.36), 0.050, HomeKit.PALE_WOOD, 7)
	m.part(3, "rope")
	for x: float in [-1.0, 1.0]:
		_hoop(m, Vector3(x * 0.432, 0.47, 0.37), 0.050, 0.014, 0.024, HomeKit.ROPE, 10)
	m.part(4, "hang")
	m.stuff = "soil"
	m.ball(Vector3(0, 0.03, -0.01), Vector3(0.37, 0.05, 0.33), SOIL_COLOR, 14, 5)
	m.stuff = ""
	_litter(m, 9, 0.055, 0.30, 0.02)


const LITTER := [Color("6f9a55"), Color("d99a3c"), Color("c9587c"), Color("8bbd62"), Color("f2dfb4"), Color("b5522f")]


## Leaves and petals lying about on a mound that is `tall` in the middle.
static func _litter(m: MeshKit, count: int, low: float, wide: float, tall: float) -> void:
	for i in count:
		var a := i * 2.4
		var r := wide * sqrt((i + 0.5) / count)
		var y := low + tall * (1.0 - pow(r / wide, 2.0) * 0.8)
		m.blade(Vector3(cos(a) * r, y, sin(a) * r * 0.86 - 0.01), Vector3(cos(a * 1.7) * 0.10, 0.035, sin(a * 1.7) * 0.10), 0.034, (LITTER[i % LITTER.size()] as Color).darkened(0.10), m.vary(LITTER[i % LITTER.size()], 0.05), 0.4, 0.0)


## What lies in the heap: `leaves` from 0 to 3 and `soil` from 0 to 3.
static func heaped(leaves: int, soil: int) -> Mesh:
	return _once("heap %d %d" % [leaves, soil], func(m: MeshKit) -> void:
		var tall := 0.10 + 0.075 * soil
		if soil > 0:
			m.stuff = "soil"
			m.ball(Vector3(0, 0.05, -0.02), Vector3(0.38, tall + 0.05, 0.335), func(u: float, v: float, _p: Vector3) -> Color: return SOIL_COLOR.darkened(0.22 + 0.10 * sin(u * 41.0) * sin(v * 23.0)), 18, 8, 0.05)
			for i in 7:
				m.ball(Vector3(-0.24 + 0.08 * i, 0.055, 0.29 + 0.02 * (i % 3)), 0.030 + 0.008 * (i % 2), SOIL_COLOR.darkened(0.15), 6, 4)
			m.stuff = ""
		if leaves > 0:
			var up := 0.05 + (tall if soil > 0 else 0.0)
			m.stuff = "leaf_clump"
			m.ball(Vector3(0, up * 0.6, -0.04), Vector3(0.33, 0.06 + up * 0.4 + 0.035 * leaves, 0.29), Color("6b7a3c"), 14, 6, 0.08)
			m.stuff = ""
			_litter(m, 22 + 12 * leaves, up + 0.02, 0.31, 0.05 + 0.035 * leaves))


## A jar of honey waiting beside the door.
static func honey_jar() -> Mesh:
	return _once("honey", func(m: MeshKit) -> void:
		m.glow = 0.32
		HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.070], [0.02, 0.088], [0.11, 0.092], [0.135, 0.076]], Color("eda12c"), 14)
		m.glow = 0.0
		m.ball(Vector3(0, 0.150, 0), Vector3(0.094, 0.030, 0.094), Color("f6ead0"), 14, 6)
		for i in 7:
			var a := i * TAU / 7.0
			m.ball(Vector3(cos(a) * 0.082, 0.128, sin(a) * 0.082), Vector3(0.026, 0.020, 0.026), Color("d9694a") if i % 2 else Color("f6ead0"), 6, 4)
		m.ball(Vector3(0, 0.065, 0.088), Vector3(0.036, 0.030, 0.010), Color("fbf3dc"), 8, 5))


static func bee() -> Mesh:
	return _once("bee", func(m: MeshKit) -> void:
		m.glow = 0.15
		m.ball(Vector3.ZERO, Vector3(0.036, 0.034, 0.052), func(_u: float, _v: float, p: Vector3) -> Color: return Color("3a2a24") if absf(fposmod(p.z * 26.0, 1.0) - 0.5) > 0.27 else Color("f7bf34"), 8, 9)
		m.ball(Vector3(0, 0.004, 0.050), 0.024, Color("3a2a24"), 7, 5)
		m.glow = 0.5
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(s * 0.044, 0.036, -0.006), Vector3(0.042, 0.008, 0.026), Color("f4f7f4"), 7, 4)
		m.glow = 0.0)


# --- Small birds -------------------------------------------------------------------------------------------------------


## A fairy wren. Its middle is where its feet are.
static func small_bird(look: Look, which: int) -> Animal:
	return Regulars.make(look, "fairy_wren", which % Animal.kinds("fairy_wren").size())


# --- What else is on them -----------------------------------------------------------------------------------------------


static func own(thing: Dictionary, key: String, usual: Variant) -> Variant:
	var look: Variant = thing.get("look")
	return look.get(key, usual) if look is Dictionary else usual


## The flower in each of the five jars, "" for an empty one.
static func flowers_in(stand: Dictionary) -> Array:
	var out := ["", "", "", "", ""]
	var kept: Variant = own(stand, "flowers", [])
	if kept is Array:
		for i in mini(5, kept.size()):
			if kept[i] is String and BLOOMS.has(kept[i]):
				out[i] = kept[i]
	return out


static func climber(trellis: Dictionary) -> String:
	var id: Variant = own(trellis, "flower", "")
	return id if id is String and BLOOMS.has(id) else ""


## Whether something in the frame has grown too tall for its lid.
static func outgrown(frame: Dictionary, sim: Sim) -> Dictionary:
	for cell: Vector2i in sim.cells(frame.id, Sim.tile_of(frame), int(frame.turn)):
		var plant := sim.plant_at(cell)
		if not plant.is_empty() and PlantModels.height(plant.id, int(plant.stage)) > ROOM:
			return plant
	return {}


static func lid_is_up(frame: Dictionary, sim: Sim) -> bool:
	return own(frame, "lid", "up") == "up" or not outgrown(frame, sim).is_empty()


## What a scarecrow has on, by slot, as {id, dye}.
static func wears(crow: Dictionary, sim: Sim) -> Dictionary:
	var out := {}
	for slot: String in Wardrobe.SLOTS:
		for item: Dictionary in Wardrobe.on_scarecrow(sim, int(crow.uid)):
			if Wardrobe.about(item.id).slot == slot:
				out[slot] = Wardrobe.look_of(item)
	return out


static func state(thing: Dictionary, sim: Sim) -> String:
	match thing.id:
		"scarecrow": return str(wears(thing, sim))
		"glasshouse_frame": return str(lid_is_up(thing, sim))
		Heap.ID: return "%d %d" % [Heap.holds(thing), Heap.soil(thing)]
		"beehive": return str(honey_waits(thing, sim))
	return ""


static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	match thing.id:
		"trellis":
			look.put_mesh(vine(climber(thing)), node)
		"flower_stand":
			var on := flowers_in(thing)
			for i in 5:
				if on[i] != "":
					look.put_mesh(bunch(on[i]), node, JARS[i])
		"scarecrow":
			var worn := wears(thing, sim)
			if not worn.is_empty():
				look.put_mesh(dressed(worn), node)
		"glasshouse_frame":
			node.get_node("lid").rotation.x = LID_OPEN if lid_is_up(thing, sim) else 0.0
		Heap.ID:
			if Heap.holds(thing) + Heap.soil(thing) > 0:
				look.put_mesh(heaped(ceili(Heap.holds(thing) / 2.0), ceili(Heap.soil(thing) / 2.0)), node)
		"beehive":
			if honey_waits(thing, sim):
				look.put_mesh(honey_jar(), node, JAR_AT)


const JAR_AT := Vector3(0.27, 0.408, 0.27)


# --- Honey --------------------------------------------------------------------------------------------------------------


## Grown plants in flower within three tiles of a hive, the nearest first.
static func flowers_near(hive: Dictionary, sim: Sim) -> Array:
	var at := Sim.tile_of(hive)
	var out: Array = sim.state.home.plants.filter(func(p: Dictionary) -> bool:
		var off := Sim.tile_of(p) - at
		var tags: Array = sim.content.plants.get(p.id, {}).get("tags", [])
		return maxi(absi(off.x), absi(off.y)) <= 3 and ("flower" in tags or "nectar" in tags) and sim.is_grown(p))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (Sim.tile_of(a) - at).length_squared() < (Sim.tile_of(b) - at).length_squared())
	return out


static func has_bees(hive: Dictionary, sim: Sim) -> bool:
	return flowers_near(hive, sim).size() >= 2


## The day by the player's own clock, as text.
static func today(sim: Sim) -> String:
	return Time.get_date_string_from_unix_time(int(float(sim.state.last_seen_utc) + GameClock.zone()))


## One jar a day, from the day after the bees came. It waits as long as it has to.
static func honey_waits(hive: Dictionary, sim: Sim) -> bool:
	var last: Variant = own(hive, "honey", "")
	return last is String and last != "" and last != today(sim)


## Everything beyond the things themselves that wants an improved copy.
static func make_more() -> void:
	for id: String in BLOOMS:
		bunch(id)
		vine(id)
	vine("")
	for leaves in 4:
		for soil in 4:
			if leaves + soil > 0:
				heaped(leaves, soil)
	honey_jar()
	bee()
