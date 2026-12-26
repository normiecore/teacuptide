extends RefCounted
## What hangs on walls (core/hanging.gd). Everything here is drawn from the middle of the tile in front of the wall, with
## its back at BACK. The first ones are how things that can stand on the floor look when they hang. See FurnitureModels
## for what the constants mean.

const Craft := preload("res://look/models/home/craft.gd")
const Show := preload("res://look/models/home/show.gd")
const Indoors := preload("res://look/models/home/indoors.gd")

const BACK := -0.41  ## Where a wall drawn with Build has its face. World/room.gd's are a little further off, see Home.rest_of.
const HEIGHT := {"one_wall_shelf": 1.44, "three_wall_shelf": 1.70, "hung_painting": 1.80, "hung_picture_frame": 1.90, "hung_large_picture_frame": 1.98, "hung_harbour_clock": 1.95, "hung_mirror": 1.98, "hung_keepsake_shelf": 1.75,
	"wall_hanging": 1.86, "wall_lamp": 1.70, "wall_lamp_off": 1.70}
const UNDER := {"one_wall_shelf": [], "three_wall_shelf": [], "hung_painting": [], "hung_picture_frame": [], "hung_large_picture_frame": [], "hung_harbour_clock": [], "hung_mirror": [], "hung_keepsake_shelf": [], "wall_hanging": [], "wall_lamp": []}
const TOUCH := {"one_wall_shelf": [Vector3(0, 1.30, BACK)], "three_wall_shelf": [Vector3(0, 0.90, BACK), Vector3(0, 1.30, BACK), Vector3(0, 1.72, BACK)], "hung_painting": [Vector3(0, 1.40, BACK)], "hung_picture_frame": [Vector3(0, 1.42, BACK)], "hung_large_picture_frame": [Vector3(0, 1.60, BACK), Vector3(0, 1.15, BACK)], "hung_harbour_clock": [Vector3(0, 1.50, BACK)],
	"hung_mirror": [Vector3(0, 1.65, BACK), Vector3(0, 1.20, BACK)], "hung_keepsake_shelf": [Vector3(0, 1.12, BACK), Vector3(0, 1.52, BACK)],
	"wall_hanging": [Vector3(0, 1.60, BACK), Vector3(0, 1.15, BACK)], "wall_lamp": [Vector3(0, 1.52, BACK)]}
const PAINT := {"hung_picture_frame": Show.PAINT.picture_frame, "hung_large_picture_frame": Show.PAINT.large_picture_frame, "hung_harbour_clock": Show.PAINT.harbour_clock, "wall_hanging": HomeKit.CORAL}
const MATTER := {"one_wall_shelf": "wood", "three_wall_shelf": "wood", "hung_painting": "wood", "hung_picture_frame": "wood", "hung_large_picture_frame": "wood", "hung_harbour_clock": "wood", "hung_mirror": "wood", "hung_keepsake_shelf": "wood",
	"wall_hanging": "cloth", "wall_lamp": "metal"}
const MOVES := {"hung_harbour_clock": {"hour": DIAL, "minute": DIAL}, "hung_picture_frame": {"picture": Vector3.ZERO}, "hung_large_picture_frame": {"picture": Vector3.ZERO}}
const LAMPS := {"wall_lamp": [Vector3(0, 1.56, -0.18), 0.70]}
const SHELF := {"one_wall_shelf": [Vector3(-0.21, 1.265, -0.26), Vector3(0.21, 1.265, -0.26)], "three_wall_shelf": [Vector3(-0.21, 1.685, -0.26), Vector3(0.21, 1.685, -0.26), Vector3(-0.21, 1.265, -0.26), Vector3(0.21, 1.265, -0.26), Vector3(-0.21, 0.845, -0.26), Vector3(0.21, 0.845, -0.26)], "hung_keepsake_shelf": [Vector3(-0.21, 1.475, -0.26), Vector3(0.21, 1.475, -0.26), Vector3(-0.21, 1.055, -0.26), Vector3(0.21, 1.055, -0.26)]}

const DIAL := Vector3(0, 1.50, -0.27)
const PICTURE := Vector3(0, 1.40, BACK + 0.045)
const LARGE_AT := 1.37  ## The middle of a large frame.
const WAYS := ["bands", "waves", "sun"]  ## What can be woven into a hanging.


static func own_look(thing: Dictionary) -> String:
	var look: Variant = thing.get("look")
	return str(look.get("painting", "")) if thing.id == "hung_painting" and look is Dictionary else ""


static func own_mesh(_id: String, own: String) -> ArrayMesh:
	var m := MeshKit.new(4)
	_frame(m)
	return ClothesModels.joined([m.mesh(), Craft._moved(Paintings.mesh(Craft.sim, own, 0.70, 0.53), Transform3D(Basis(), PICTURE))])


static func drawn(thing: Dictionary, sim: Sim) -> String:
	if thing.id == "wall_hanging":
		return "wall_hanging~" + way_of(thing)
	return ObjectModels.shown_as(thing.id, sim.is_on(thing))


static func way_of(thing: Dictionary) -> String:
	var way := str(HomeSet.own(thing, "woven", WAYS[0]))
	return way if way in WAYS else WAYS[0]


static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	match thing.id:
		"hung_harbour_clock":
			Show.set_hands(node)
		"hung_picture_frame", "hung_large_picture_frame":
			var large: bool = thing.id == "hung_large_picture_frame"
			var part := Show._instead(node, "picture", Show.in_frame(sim, thing, Show.LARGE if large else Show.FRAME), look)
			part.position = Vector3(0, LARGE_AT if large else 1.42, BACK + 0.052)


static func state(thing: Dictionary, sim: Sim) -> String:
	return PhotoModels.state(thing, sim) if thing.id in ["hung_picture_frame", "hung_large_picture_frame"] else ""


static func make_more() -> void:
	for way: String in WAYS:
		ObjectModels.get_mesh("wall_hanging~" + way)


# --- What stands on the floor as well -----------------------------------------------------------------------------


## The same gold frame, on a cord over a nail.
static func _frame(m: MeshKit) -> void:
	var wide := 0.74
	var tall := 0.57
	m.part(1, "hang")
	m.xf = Transform3D(Basis(), PICTURE)
	m.box(Vector3(0, 0, -0.02), Vector3(wide - 0.02, tall - 0.02, 0.03), Color("fbf3e0"), Vector3.ZERO, 0.002)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(-wide * 0.5, s * tall * 0.5, 0), Vector3(wide * 0.5, s * tall * 0.5, 0)], [0.030, 0.030], HomeKit.GOLD, 8, 1)
		m.tube([Vector3(s * wide * 0.5, -tall * 0.5, 0), Vector3(s * wide * 0.5, tall * 0.5, 0)], [0.030, 0.030], HomeKit.GOLD, 8, 1)
		for t: float in [-1.0, 1.0]:
			m.ball(Vector3(s * wide * 0.5, t * tall * 0.5, 0.004), 0.040, HomeKit.GOLD.lightened(0.12), 8, 6)
	m.xf = Transform3D.IDENTITY
	_cord(m, 0.26, PICTURE.y + tall * 0.5, 1.80)


static func _cord(m: MeshKit, half: float, from: float, to: float) -> void:
	m.part(2, "rope")
	m.tube([Vector3(-half, from, BACK + 0.02), Vector3(0, to, BACK + 0.03), Vector3(half, from, BACK + 0.02)], [0.009, 0.009, 0.009], HomeKit.ROPE, 5, 2)
	m.ball(Vector3(0, to, BACK + 0.03), 0.022, HomeKit.BRASS, 7, 5)


static func _hung_painting(m: MeshKit) -> void:
	_frame(m)
	m.part(3, "drape")  # Until there is a real one: the sea and an island.
	m.xf = Transform3D(Basis(), PICTURE)
	m.glow = -2.6
	for p: Array in [[0.0, 0.135, 0.70, 0.26, "a9cfd6"], [0.0, -0.055, 0.70, 0.13, "3f74a8"], [0.0, -0.19, 0.70, 0.15, "e6cf95"]]:
		m.box(Vector3(p[0], p[1], 0.0), Vector3(p[2], p[3], 0.006), Color(p[4]), Vector3.ZERO, 0.0)
	m.ball(Vector3(-0.16, 0.012, 0.004), Vector3(0.15, 0.065, 0.007), Color("6b9450"), 14, 6)
	m.glow = 0.0
	m.xf = Transform3D.IDENTITY


static func _hung_picture_frame(m: MeshKit) -> void:
	var painted: Color = PAINT.hung_picture_frame
	m.part(1, "hang")
	m.xf = Transform3D(Basis(), Vector3(0, 1.42, BACK + 0.04))
	Relief.slab(m, Vector3(0, 0, -0.015), Vector3(0.90, 0.70, 0.04), HomeKit.PALE_WOOD, 9.0, 12)
	var half: Vector2 = Show.FRAME * 0.5 + Vector2.ONE * 0.022
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(-half.x, s * half.y, 0.02), Vector3(0, s * half.y, 0.028), Vector3(half.x, s * half.y, 0.02)], [0.052, 0.044, 0.052], painted, 7, 3)
		m.tube([Vector3(s * half.x, -half.y, 0.02), Vector3(s * half.x, 0, 0.028), Vector3(s * half.x, half.y, 0.02)], [0.052, 0.044, 0.052], painted, 7, 3)
		for t: float in [-1.0, 1.0]:
			m.ball(Vector3(s * half.x, t * half.y, 0.03), Vector3(0.070, 0.070, 0.055), painted.lightened(0.12), 8, 5)
	Show._scallop(m, Vector3(0, half.y + 0.03, 0.05), 0.105, Color("f0c9a8"))
	m.xf = Transform3D.IDENTITY


static func _hung_picture_frame__picture(m: MeshKit) -> void:
	m.xf = Transform3D(Basis(), Vector3(0, 1.42, BACK + 0.052))
	PaintingModels.draw(m, {"w": Paintings.WIDE, "h": Paintings.HIGH, "dabs": PaintingModels.first_dabs()}, Show.FRAME.x, Show.FRAME.y)
	m.xf = Transform3D.IDENTITY


static func _hung_large_picture_frame(m: MeshKit) -> void:
	m.part(1, "hang")
	m.xf = Transform3D(Basis(), Vector3(0, LARGE_AT, BACK + 0.04))
	Show._large_sides(m, PAINT.hung_large_picture_frame)
	m.xf = Transform3D.IDENTITY


static func _hung_large_picture_frame__picture(m: MeshKit) -> void:
	m.xf = Transform3D(Basis(), Vector3(0, LARGE_AT, BACK + 0.052))
	PaintingModels.draw(m, {"w": Paintings.WIDE, "h": Paintings.HIGH, "dabs": PaintingModels.first_dabs()}, Show.LARGE.x, Show.LARGE.x * 0.75)
	m.xf = Transform3D.IDENTITY


## The clock without its post: a shallow drum flat on the wall.
static func _hung_harbour_clock(m: MeshKit) -> void:
	var painted: Color = PAINT.hung_harbour_clock
	m.part(1, "hang")
	m.xf = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, DIAL.y, BACK))
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.37], [0.07, 0.385], [0.13, 0.36], [0.135, 0.31], [0.115, 0.30]], painted, 24)
	HomeKit.turned(m, Vector3.ZERO, [[0.115, 0.335], [0.155, 0.345], [0.165, 0.325], [0.145, 0.300], [0.115, 0.300]], HomeKit.BRASS, 24)
	HomeKit.turned(m, Vector3.ZERO, [[0.105, 0.305], [0.115, 0.20], [0.117, 0.0]], Color("fbf3df"), 24)
	m.xf = Transform3D.IDENTITY
	m.part(2, "hang")
	Relief.facing(m, Vector3(0, DIAL.y, BACK + 0.112))
	for i in 12:
		var way := Vector2.from_angle(PI * 0.5 - i * TAU / 12.0)
		var big := i % 3 == 0
		Relief.stroke(m, [way * (0.205 if big else 0.232), way * 0.262], 0.021 if big else 0.012, 0.012, HomeKit.IRON if big else Color("8a7f78"), Relief.flat(1.0))
	m.xf = Transform3D.IDENTITY
	Show._scallop(m, Vector3(0, DIAL.y + 0.36, BACK + 0.07), 0.13, HomeKit.GOLD)


static func _hand(m: MeshKit, long: float, wide: float, up: float) -> void:
	Relief.facing(m, Vector3(0, DIAL.y, BACK + up))
	Relief.stroke(m, [Vector2(0, -0.045), Vector2(0, long * 0.55), Vector2(0, long)], [wide * 0.8, wide, wide * 0.45], 0.012, Color("332c3a"), Relief.flat(1.0))
	Relief.disc(m, Vector2.ZERO, wide * 1.7, 0.018, HomeKit.BRASS, Relief.flat(1.0), 0.0, null, 10)
	m.xf = Transform3D.IDENTITY


static func _hung_harbour_clock__hour(m: MeshKit) -> void:
	_hand(m, 0.155, 0.030, 0.124)


static func _hung_harbour_clock__minute(m: MeshKit) -> void:
	_hand(m, 0.250, 0.020, 0.138)


static func _hung_mirror(m: MeshKit) -> void:
	var wood: Color = Indoors.HONEY
	var mid := Vector3(0, 1.42, BACK + 0.045)
	m.part(1, "hang")
	m.tube(range(33).map(func(i: int) -> Vector3: return mid + Vector3(cos(i * TAU / 32.0) * 0.30, sin(i * TAU / 32.0) * 0.46, 0)), range(33).map(func(_i: int) -> float: return 0.045), wood, 7, 32)
	m.part(2, "light")
	m.glow = -2.6  # Clear, without the flecks of the glaze.
	m.surf(24, 6, func(u: float, v: float) -> Vector3:
		return mid + Vector3(cos(u * TAU) * 0.285 * (1.0 - v), sin(u * TAU) * 0.445 * (1.0 - v), 0.010), func(_u: float, _v: float, p: Vector3) -> Color:
			var slant := p.x * 0.9 + (p.y - mid.y)
			var c := Color("8fc3cf").lerp(Color("cfe8e6"), clampf(0.5 + slant * 0.8, 0.0, 1.0))
			return Color("f4fbf6") if absf(slant - 0.16) < 0.055 or absf(slant - 0.30) < 0.022 else c, true, true)
	m.glow = 0.0
	m.part(3, "hang")
	Indoors._shell_top(m, mid + Vector3(0, 0.475, 0.0))


static func _hung_keepsake_shelf(m: MeshKit) -> void:
	_boards(m, [1.03, 1.45])


static func _one_wall_shelf(m: MeshKit) -> void:
	_boards(m, [1.24])


static func _three_wall_shelf(m: MeshKit) -> void:
	_boards(m, [0.82, 1.24, 1.66])


## Boards at these heights, with a painted panel behind them.
static func _boards(m: MeshKit, at: Array) -> void:
	for y: float in at:
		m.part(1 if y < 1.2 else 2, "lay")
		m.box(Vector3(0, y, BACK + 0.15), Vector3(0.90, 0.045, 0.30), Color("c4a57c"))
		for x: float in [-0.34, 0.34]:
			m.tube([Vector3(x, y - 0.14, BACK + 0.02), Vector3(x, y - 0.09, BACK + 0.10), Vector3(x, y - 0.02, BACK + 0.22)], [0.020, 0.020, 0.018], HomeKit.DARK_WOOD, 6, 4)
	m.part(3, "hang")
	m.box(Vector3(0, (at[0] + at[-1]) * 0.5 + (0.02 if at.size() > 1 else 0.10), BACK + 0.012), Vector3(0.80, maxf(0.20, at[-1] - at[0]), 0.022), Color("4f7f86"), Vector3.ZERO, 0.002)


# --- What only hangs -----------------------------------------------------------------------------------------------


static func _wall_hanging(m: MeshKit) -> void:
	_woven(m, "bands")


static func _wall_hanging_bands(m: MeshKit) -> void:
	_woven(m, "bands")


static func _wall_hanging_waves(m: MeshKit) -> void:
	_woven(m, "waves")


static func _wall_hanging_sun(m: MeshKit) -> void:
	_woven(m, "sun")


## Thick cloth on a stick of driftwood, with a fringe that isn't quite even.
static func _woven(m: MeshKit, way: String) -> void:
	var cloth: Color = PAINT.wall_hanging
	var top := 1.68
	var low := 1.02
	var half := 0.31
	m.part(1, "hang")
	m.stuff = "wood"
	m.tube([Vector3(-0.42, top + 0.01, BACK + 0.045), Vector3(0, top - 0.005, BACK + 0.05), Vector3(0.42, top + 0.015, BACK + 0.045)], [0.022, 0.026, 0.020], HomeKit.PALE_WOOD, 7, 4)
	m.stuff = ""
	_cord(m, 0.36, top + 0.02, 1.84)
	m.part(3, "drape")
	m.stuff = "cloth"
	m.surf(24, 28, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 2.0 * half, lerpf(top - 0.01, low, v), BACK + 0.050 + 0.012 * sin(u * 13.0) * v),
		func(u: float, v: float, _p: Vector3) -> Color:
			var x := (u - 0.5) * 2.0
			match way:
				"waves":
					var k := v * 6.0 + 0.45 * absf(sin(u * PI * 3.0))
					return [cloth, HomeKit.CREAM, HomeKit.SEA][int(k) % 3]
				"sun":
					var gap := Vector2(x * half, (v - 0.42) * (top - low)).length()
					if v > 0.66:
						return HomeKit.SEA if int(v * 28.0) % 4 < 3 else HomeKit.CREAM
					return cloth if gap < 0.15 else (HomeKit.CREAM if gap < 0.18 or int(gap * 26.0) % 2 else HomeKit.GOLD.lerp(HomeKit.CREAM, 0.35))
			var band := int(v * 9.0)
			if band in [2, 6]:
				return HomeKit.CREAM if absf(fposmod(u * 6.0, 1.0) - 0.5) * 2.0 > fposmod(v * 9.0, 1.0) else HomeKit.SEA
			return HomeKit.CREAM if band in [1, 3, 5, 7] else cloth, false, true)
	for i in 13:
		var x := lerpf(-half + 0.015, half - 0.015, i / 12.0)
		m.tube([Vector3(x, low + 0.01, BACK + 0.05), Vector3(x + 0.004 * sin(i * 2.1), low - 0.10 - 0.018 * sin(i * 1.7), BACK + 0.05)], [0.012, 0.007], HomeKit.CREAM, 5, 1)
	m.stuff = ""


static func _wall_lamp(m: MeshKit) -> void:
	_sconce(m, true)


static func _wall_lamp_off(m: MeshKit) -> void:
	_sconce(m, false)


## A flame on a small brass arm, with a scallop standing in front of it.
static func _sconce(m: MeshKit, lit: bool) -> void:
	m.part(1, "hang")
	m.ball(Vector3(0, 1.38, BACK + 0.015), Vector3(0.075, 0.11, 0.025), HomeKit.BRASS, 14, 6)
	m.tube([Vector3(0, 1.37, BACK + 0.03), Vector3(0, 1.33, BACK + 0.12), Vector3(0, 1.38, BACK + 0.17), Vector3(0, 1.42, BACK + 0.17)], [0.018, 0.018, 0.018, 0.018], HomeKit.BRASS, 7, 8)
	HomeKit.turned(m, Vector3(0, 1.41, BACK + 0.17), [[0.0, 0.0], [0.0, 0.07], [0.03, 0.095], [0.035, 0.08], [0.02, 0.0]], HomeKit.BRASS, 14)
	m.part(2, "light")
	m.glow = 1.0 if lit else 0.0
	m.ball(Vector3(0, 1.52, BACK + 0.15), Vector3(0.045, 0.085, 0.045), HomeKit.GLOW if lit else Color("e9dcc0"), 9, 7)
	m.glow = 0.55 if lit else 0.0
	Show._scallop(m, Vector3(0, 1.45, BACK + 0.235), 0.17, Color("f3b38f"))
	m.glow = 0.0
