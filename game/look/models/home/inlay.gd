extends RefCounted
## Things with something of the player's own set into them: a table with their tiles in its top, a chest with a find from the
## sea in its lid, and a bed with curtains and somebody's patchwork. See FurnitureModels for what the constants here mean,
## and core/layered.gd for things made of other things.

const Kit := preload("res://look/models/home/kitchen.gd")
const Dining := preload("res://look/models/home/dining.gd")
const Indoors := preload("res://look/models/home/indoors.gd")
const Finds := preload("res://look/models/home/finds.gd")

const HEIGHT := {"tiled_table": 0.70, "captains_chest": 0.86, "canopy_bed": 2.10}
const SEATS := {"canopy_bed": [[Vector3(0.80, 0.73, 0.0), PI * 0.5, "lie"]]}
const UNDER := {"tiled_table": [0.94, 0.46, 0.80], "captains_chest": [0.90, 0.43, 0.88], "canopy_bed": [1.02, 0.50, 0.80]}
const TOUCH := {
	"tiled_table": [Vector3(-0.47, 0.70, 0.215), Vector3(0.47, 0.70, 0.215), Vector3(-0.47, 0.70, -0.215), Vector3(0.47, 0.70, -0.215), Vector3(0, 0.66, 0), Vector3(0, 0.3, 0)],
	"captains_chest": [Vector3(-0.45, 0.5, 0), Vector3(0.45, 0.5, 0), Vector3(0, 0.6, 0), Vector3(-0.45, 0.2, 0.3), Vector3(0.45, 0.2, 0.3)],
	"canopy_bed": [Vector3(-0.6, 0.55, 0), Vector3(0, 0.5, 0), Vector3(0.6, 0.5, 0), Vector3(-0.8, 1.2, 0)],
}
const MOVES := {"captains_chest": {"lid": Vector3(0, RIM, -0.335)}}
const MATTER := {"tiled_table": "wood", "captains_chest": "wood", "canopy_bed": "wood"}

const TOP := Dining.TOP  ## Where a dish stands on the tiles.
const INNER := Vector2(1.72, 0.80)  ## All of the tiles together.
const RIM := 0.47  ## How high the chest is where its lid begins.
const LID_OPEN := -1.32  ## How far the lid goes up. Any further, and what is set in it would reach over its own ground.
const FLOOR := 0.20  ## Of the chest, inside.
## Where things stand in the chest, two rows of four.
const SHELF := {"captains_chest": [Vector3(-0.555, FLOOR, -0.165), Vector3(-0.185, FLOOR, -0.165), Vector3(0.185, FLOOR, -0.165), Vector3(0.555, FLOOR, -0.165),
	Vector3(-0.555, FLOOR, 0.165), Vector3(-0.185, FLOOR, 0.165), Vector3(0.185, FLOOR, 0.165), Vector3(0.555, FLOOR, 0.165)]}
const OAK := Color("9c6b42")
const COPPER := Color("d07a45")
const PATINA := Color("5fa894")
const HONEY := Color("b9824e")

## The tiles, the curtains and the lid of a thing in its picture, made of nobody's own.
const SOME_TILES := [{"glaze": "white"}, {"glaze": "blue_glory"}, {"glaze": "wattle"}, {"glaze": "white"}]
const SOME_STRIPES := ["", "white"]  ## The first is the coral of a usual quilt.


# --- What is one of a kind --------------------------------------------------------------------------------------------


## Only what shows on the thing itself. What lies on it or in it is put there by dress() and by the home.
static func own_look(thing: Dictionary) -> String:
	match thing.get("id", ""):
		"tiled_table":
			var faces := TileLay.tiles(thing)
			return "" if faces.is_empty() and TileLay.of(thing) == TileLay.ready(0, []) else JSON.stringify({"tiles": faces, "lay": TileLay.of(thing)})
		"captains_chest":
			for part: Variant in Layered.parts(thing):
				if part is Dictionary and part.get("id") in Shelf.FINDS and (part.get("look") == null or part.look is Dictionary):
					return JSON.stringify({"find": part.id, "made": Finds.own_look(part)})
		"canopy_bed":
			var out := {}
			var look: Variant = thing.get("look")
			if look is Dictionary and look.get("stripes") is Array:
				var stripes: Array = look.stripes.filter(func(s: Variant) -> bool: return s is String and (s == Pottery.WHITE or Wardrobe.dyes().has(s))).slice(0, 5)
				if not stripes.is_empty():
					out.stripes = stripes
			for part: Variant in Layered.parts(thing):
				if part is Dictionary and part.get("id") == Friends.BLANKET:
					out.sewn = Friends.tidy_sewn(part.get("sewn"))
			return "" if out.is_empty() else JSON.stringify(out)
	return ""


const KEPT := 24  ## Tables remembered. A new one is drawn at every touch while a pattern is laid.
static var _laid := []


static func own_mesh(id: String, own: String) -> ArrayMesh:
	var read: Variant = JSON.parse_string(own)
	var of: Dictionary = read if read is Dictionary else {}
	var m := MeshKit.new(hash(id) % 1000)
	match id:
		"tiled_table":
			_laid.append("%s:~%s" % [id, own])
			if _laid.size() > KEPT:
				ObjectModels._made.erase(_laid.pop_front())
			_table(m, of.get("tiles") if of.get("tiles") is Array else [], of.get("lay") if TileLay.is_one(of.get("lay")) else [])
		"captains_chest": _captains_chest(m)
		"captains_chest__lid": _lid(m, of)
		_: _bed(m, of, not id.ends_with("~bare"))
	return m.mesh()


static func state(thing: Dictionary, sim: Sim) -> String:
	match thing.id:
		"tiled_table": return Dining.state(thing, sim)
		"canopy_bed": return Blankets.code_on(sim, int(thing.get("uid", 0)))
		"captains_chest": return "" if Shelf.is_shut(thing) else "open"
	return ""


static func drawn(thing: Dictionary, sim: Sim) -> String:
	return Linen.drawn(sim, thing, thing.id)


static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	match thing.id:
		"tiled_table": Dining.dress(node, thing, look, sim)
		"canopy_bed": BlanketModels.dress(node, thing, look, sim)
		"captains_chest": node.get_node("lid").rotation.x = 0.0 if Shelf.is_shut(thing) else LID_OPEN


# --- The table --------------------------------------------------------------------------------------------------------


static func _tiled_table(m: MeshKit) -> void:
	_table(m, [], [])


## Four turned legs under a frame of oak, and the tiles let into it.
static func _table(m: MeshKit, faces: Array, lay: Array) -> void:
	if faces.is_empty():
		faces = SOME_TILES
	if lay.is_empty():
		lay = TileLay.ready(0, faces)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			m.part(1 if x < 0.0 else 2, "post")
			var at := Vector3(x * 0.845, 0, z * 0.365)
			m.stuff = "wood"
			m.tube([at, at + Vector3(0, 0.05, 0), at + Vector3(0, 0.11, 0), at + Vector3(0, 0.34, 0), at + Vector3(0, 0.50, 0), at + Vector3(0, 0.62, 0)], [0.030, 0.046, 0.028, 0.048, 0.040, 0.050], OAK.darkened(0.08), 9, 9)
			m.tube([at + Vector3(0, 0.505, 0), at + Vector3(0, 0.525, 0)], [0.054, 0.054], COPPER, 9, 1)
	m.part(3, "lay")
	for s: float in [-1.0, 1.0]:  # The boards under the edge, their lower side cut in a wave.
		_apron(m, Vector3(0, 0, s * 0.372), 0.80, false)
		_apron(m, Vector3(s * 0.852, 0, 0), 0.325, true)
	m.part(4, "lay")
	Kit.slab(m, Vector3(0, 0.640, 0), Vector3(1.80, 0.030, 0.87), OAK.darkened(0.30), 14.0, Vector3.ZERO, 12)
	for s: float in [-1.0, 1.0]:  # The frame, a little higher than the tiles, so that nothing rolls off.
		Kit.slab(m, Vector3(0, 0.662, s * 0.4325), Vector3(1.90, 0.064, 0.062), Kit.grain(m, OAK.lightened(0.10)), 7.0, Vector3.ZERO, 14)
		Kit.slab(m, Vector3(s * 0.905, 0.662, 0), Vector3(0.082, 0.060, 0.805), Kit.grain(m, OAK.lightened(0.05), false), 9.0, Vector3.ZERO, 12)
		for x: float in [-1.0, 1.0]:  # A peg at each corner.
			m.ball(Vector3(x * 0.905, 0.6935, s * 0.4325), Vector3(0.013, 0.005, 0.013), OAK.darkened(0.45), 6, 3)
	m.part(5, "set")
	m.stuff = "sand"
	m.quad(Vector3(-0.866, 0.6775, -0.404), Vector3(0.866, 0.6775, -0.404), Vector3(0.866, 0.6775, 0.404), Vector3(-0.866, 0.6775, 0.404), Color("d9c7a6"), Vector3.ZERO)
	var size := Vector2(INNER.x / TileLay.ACROSS, INNER.y / TileLay.DEEP)
	for i in TileLay.MANY:
		var look: Variant = faces[(int(lay[i]) / TileLay.TURNS) % faces.size()]
		var at := Vector3((i % TileLay.ACROSS + 0.5) * size.x - INNER.x * 0.5, 0, (i / TileLay.ACROSS + 0.5) * size.y - INNER.y * 0.5)
		_square(m, at, size, look if look is Dictionary else {}, int(lay[i]) % TileLay.TURNS)
	m.stuff = ""
	m.glow = 0.0


## Lays the grain of the wood along the first way of the last surface instead of along the second.
static func _grain_along(m: MeshKit, base: int) -> void:
	for k in range(base, m.uvs.size()):
		m.uvs[k] = Vector2(m.uvs[k].y, m.uvs[k].x)


static func _apron(m: MeshKit, at: Vector3, half: float, side: bool) -> void:
	var base := m.points.size()
	for face: float in [-1.0, 1.0]:
		m.surf(8, 1, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * 2.0
			var y := lerpf(0.545 + 0.040 * cos(x * PI) - 0.02 * absf(x), 0.630, v)
			return at + (Vector3(face * 0.013, y, x * half) if side else Vector3(x * half, y, face * 0.013)), OAK)
	m.surf(8, 1, func(u: float, v: float) -> Vector3:  # Its lower edge.
		var x := (u - 0.5) * 2.0
		var y := 0.545 + 0.040 * cos(x * PI) - 0.02 * absf(x)
		return at + (Vector3((v - 0.5) * 0.026, y, x * half) if side else Vector3(x * half, y, (v - 0.5) * 0.026)), OAK.darkened(0.25))
	_grain_along(m, base)


const ACROSS := [0.0, 0.075, 0.5, 0.925, 1.0]  ## Where a tile has its rows of points: its edge falls off within the first and the last.


## One of the player's tiles, laid as four small ones, or as one on its point with four cut corners round it.
static func _square(m: MeshKit, at: Vector3, size: Vector2, look: Dictionary, turn: int) -> void:
	var tidy := TileLay.face(look)
	var one := WareModels.about(tidy.get("ware", Wares.PLAIN), tidy.get("glaze", ""))
	var two := WareModels.about(tidy.over, tidy.get("over_glaze", "")) if tidy.has("over") else one
	m.glow = WareModels.LIT
	m.stuff = "smooth"
	if turn < 2:
		for i in 4:
			var small := size * 0.5 - Vector2(0.009, 0.009)
			var middle := at + Vector3((i % 2 - 0.5) * size.x * 0.5, 0, (i / 2 - 0.5) * size.y * 0.5)
			_glazed(m, one if (i in [0, 3]) == (turn == 0) else two, func(a: float, b: float) -> Vector3: return middle + Vector3(a * small.x * 0.5, 0, b * small.y * 0.5))
		return
	var half := size * 0.5 - Vector2(0.005, 0.005)
	_glazed(m, one if turn == 2 else two, func(a: float, b: float) -> Vector3: return at + Vector3((a - b) * 0.5 * half.x, 0, (a + b) * 0.5 * half.y) * 0.955)
	for i in 4:
		var x := 1.0 if i % 2 else -1.0
		var z := 1.0 if i / 2 else -1.0
		var about: Dictionary = two if turn == 2 else one
		var color := m.vary(Color(about.coat).darkened(0.0 if tidy.has("over") else 0.10), 0.02)
		m.surf(4, 3, func(u: float, v: float) -> Vector3:  # From the long side to the corner.
			var k: float = [0.0, 0.10, 0.82, 1.0][roundi(v * 3)]
			var along: float = lerpf(-1.0, 1.0, ACROSS[roundi(u * 4)]) * (1.0 - k)
			var out := lerpf(0.525, 0.985, k)
			var edge := 0.0 if v in [0.0, 1.0] or u in [0.0, 1.0] else 1.0
			return at + Vector3(x * (out + along * 0.475) * half.x, TOP - 0.0065 + 0.0065 * edge, z * (out - along * 0.475) * half.y), func(u: float, v: float, _p: Vector3) -> Color:
				return color.lerp(Color(about.thin), 0.45) if v in [0.0, 1.0] or u in [0.0, 1.0] else color, false, false)


static func _glazed(m: MeshKit, about: Dictionary, place: Callable) -> void:
	var color := m.vary(Color(about.coat), 0.025)
	m.surf(4, 4, func(u: float, v: float) -> Vector3:
		var a: float = ACROSS[roundi(u * 4)] * 2.0 - 1.0
		var b: float = ACROSS[roundi(v * 4)] * 2.0 - 1.0
		return place.call(a, b) + Vector3(0, TOP - (0.0065 if maxf(absf(a), absf(b)) > 0.99 else 0.0015 if maxf(absf(a), absf(b)) > 0.5 else 0.0), 0), func(u: float, v: float, _p: Vector3) -> Color:
			var edge := maxf(absf(u - 0.5), absf(v - 0.5)) * 2.0
			return color.lerp(Color(about.thin), 0.6) if edge > 0.9 else color.lerp(Color(about.deep), 0.22) if edge > 0.4 else color, false, false)


# --- The chest --------------------------------------------------------------------------------------------------------


## A point on the outline of a box with round corners, u from 0 to 1 in sixteen steps.
static func _round(u: float, half: Vector2, corner: float) -> Vector2:
	var i := posmod(roundi(u * 16), 16)
	var a := (i / 4) * PI * 0.5 + (i % 4) * PI / 6.0
	var middle: Vector2 = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][i / 4] * (half - Vector2(corner, corner))
	return middle + Vector2(cos(a), sin(a)) * corner


## Three boards high and a little wider at its foot, as a chest is that has to stand still on a ship.
static func _captains_chest(m: MeshKit) -> void:
	m.stuff = "wood"
	m.part(1, "set")
	for x: float in [-0.60, 0.60]:
		Kit.slab(m, Vector3(x, 0.030, 0), Vector3(0.12, 0.060, 0.72), OAK.darkened(0.40), 8.0, Vector3.ZERO, 12)
	m.part(2, "lay")
	const SIDE := [[0.055, 0.0], [0.055, 1.0], [0.186, 1.0], [0.193, 0.985], [0.200, 1.0], [0.326, 1.0], [0.333, 0.985], [0.340, 1.0], [RIM - 0.006, 1.0], [RIM - 0.002, 0.985]]
	var out := func(y: float) -> Vector2: return Vector2(0.835, 0.365) - Vector2(1, 1) * 0.025 * y / RIM
	var grain: Callable = Kit.grain(m, OAK)
	var base := m.points.size()
	m.surf(16, 9, func(u: float, v: float) -> Vector3:
		var row: Array = SIDE[roundi(v * 9)]
		var p: Vector2 = _round(u, out.call(row[0]), 0.030) * (1.0 if row[1] != 0.0 else 0.0)
		if row[1] == 0.985:
			p -= Vector2(signf(p.x), signf(p.y)) * 0.008
		return Vector3(p.x, row[0], p.y), func(_u: float, v: float, p: Vector3) -> Color:
			var row := roundi(v * 9)
			return OAK.darkened(0.45) if row in [3, 6] else (grain.call(0.0, 0.0, Vector3(p.x, 0, p.y + p.z)) as Color).darkened(0.10 if row in [4, 5] else 0.0), true)
	_grain_along(m, base)
	m.part(3, "drape")
	m.stuff = "cloth"
	const LINING := Color("2f6f78")
	m.surf(16, 5, func(u: float, v: float) -> Vector3:  # Over the edge and down inside, lined with blue cloth.
		var i := roundi(v * 5)
		var p := _round(u, Vector2(0.81, 0.34) - Vector2(1, 1) * [0.0, 0.026, 0.036, 0.036, 0.040, 0.040][i], 0.026) * (0.0 if i == 5 else 1.0)
		return Vector3(p.x, [RIM - 0.002, RIM - 0.002, RIM - 0.016, RIM - 0.06, FLOOR, FLOOR][i], p.y), func(_u: float, v: float, _p: Vector3) -> Color:
			return [OAK.lightened(0.12), OAK.lightened(0.12), LINING.lightened(0.25), LINING, LINING.darkened(0.25), LINING.darkened(0.12)][roundi(v * 5)], true, false)
	m.part(4, "hang")
	for x: float in [-0.50, 0.50]:
		_band(m, [Vector3(x, 0.060, 0.362), Vector3(x, 0.26, 0.352), Vector3(x, RIM - 0.012, 0.341)], Vector3.BACK)
	for x: float in [-1.0, 1.0]:  # A shoe of copper on each corner.
		for z: float in [-1.0, 1.0]:
			m.stuff = "brass"
			m.ball(Vector3(x * 0.797, 0.100, z * 0.327), Vector3(0.052, 0.048, 0.052), COPPER.darkened(0.06), 7, 4)
	m.stuff = "brass"
	Kit.slab(m, Vector3(0, 0.390, 0.352), Vector3(0.13, 0.120, 0.022), COPPER, 4.0, Vector3.ZERO, 12)
	m.ball(Vector3(0, 0.392, 0.366), Vector3(0.015, 0.018, 0.005), Color("2b2a33"), 7, 4)
	m.part(5, "rope")
	for s: float in [-1.0, 1.0]:  # A loop of rope at each end, through two wooden cleats.
		m.stuff = "wood"
		for z: float in [-0.15, 0.15]:
			m.ball(Vector3(s * 0.832, 0.355, z), Vector3(0.034, 0.040, 0.038), OAK.darkened(0.30), 6, 4)
		m.stuff = "rope"
		m.tube([Vector3(s * 0.850, 0.350, -0.185), Vector3(s * 0.862, 0.352, -0.15), Vector3(s * 0.880, 0.285, -0.10), Vector3(s * 0.885, 0.245, 0.0), Vector3(s * 0.880, 0.285, 0.10), Vector3(s * 0.862, 0.352, 0.15), Vector3(s * 0.850, 0.350, 0.185)],
			[0.028, 0.017, 0.019, 0.021, 0.019, 0.017, 0.028], func(u: float, v: float, _p: Vector3) -> Color: return HomeKit.ROPE.darkened(0.16 * (0.5 + 0.5 * sin(v * 70.0 + u * TAU))), 6, 12)
	m.stuff = ""


## A strap of copper along `path`, which goes green where nobody touches it. `out` is the way its face looks.
static func _band(m: MeshKit, path: Array, out: Vector3) -> void:
	m.stuff = "brass"
	var last := path.size() - 1
	m.surf(3, last, func(u: float, v: float) -> Vector3:
		var i := roundi(v * last)
		var face: Vector3 = out
		if last > 2:  # Round the lid.
			var a: Vector3 = path[maxi(i - 1, 0)]
			var b: Vector3 = path[mini(i + 1, last)]
			face = (b - a).cross(Vector3.RIGHT).normalized()
			face = face if face.dot((path[i] as Vector3) - Vector3(path[i].x, RIM - 0.05, 0)) > 0.0 else -face
		return path[i] + Vector3([-0.040, -0.034, 0.034, 0.040][roundi(u * 3)], 0, 0) + face * (0.009 if roundi(u * 3) in [1, 2] else -0.006),
		func(u: float, _v: float, _p: Vector3) -> Color: return COPPER.lerp(PATINA, 0.35) if u in [0.0, 1.0] else COPPER, false, false)
	for i in range(0, last + 1, 2 if last > 2 else 1):
		if last > 2 and i in [0, last]:
			continue
		var at: Vector3 = path[i]
		var to := out if last <= 2 else (at - Vector3(at.x, RIM - 0.05, 0)).normalized()
		m.ball(at + to * 0.009 + Vector3(0, 0.022 if last <= 2 and i == 0 else -0.022 if last <= 2 and i == last else 0.0, 0), Vector3(0.012, 0.012, 0.012), COPPER.lightened(0.18), 5, 3)


const SLATS := 7
const ARCH := Vector2(0.350, 0.245)  ## Half as deep as the lid, and how high it is over its straight edge.


static func _captains_chest__lid(m: MeshKit) -> void:
	_lid(m, {})


## A point of the arch, t from the back edge over to the front.
static func _over(t: float, out := 0.0) -> Vector2:
	var a := PI * (1.0 - t)
	return Vector2(cos(a) * (ARCH.x + out), RIM + 0.030 + sin(a) * (ARCH.y + out))  # z and y.


## Slats bent over like half a barrel, two copper straps, and in the middle whatever was chosen for it, in a ring of copper.
static func _lid(m: MeshKit, own: Dictionary) -> void:
	m.stuff = "wood"
	m.part(6, "lay")
	const STEPS := SLATS * 3
	var grain: Callable = Kit.grain(m, OAK.lightened(0.06))
	var base := m.points.size()
	m.surf(5, STEPS + 2, func(u: float, v: float) -> Vector3:
		var i := roundi(v * (STEPS + 2))
		var end: float = [-0.822, -0.815, -0.27, 0.27, 0.815, 0.822][roundi(u * 5)]
		var in_ := 0.010 if absf(end) > 0.82 else 0.0
		if i in [0, STEPS + 2]:
			return Vector3(end, RIM + 0.001, (ARCH.x - in_) * (-1.0 if i == 0 else 1.0))
		var slat := (i - 1) / 3
		var part := (i - 1) % 3
		var t: float = (slat + [0.0, 0.07, 0.93][part]) / SLATS
		var p := _over(t, -in_ - (0.008 if part == 0 and i != 1 and i != STEPS + 1 else 0.0))
		return Vector3(end, p.y, p.x), func(_u: float, v: float, p: Vector3) -> Color:
			var i := roundi(v * (STEPS + 2))
			if i > 1 and i <= STEPS and (i - 1) % 3 == 0:
				return OAK.darkened(0.45)
			return (grain.call(0.0, 0.0, p) as Color).darkened(0.09 if ((i - 1) / 3) % 2 else 0.0))
	_grain_along(m, base)
	for s: float in [-1.0, 1.0]:  # The half round boards at its ends.
		m.surf(12, 1, func(u: float, v: float) -> Vector3:
			var p := _over(u, -0.010)
			return Vector3(s * 0.8215, lerpf(RIM + 0.001, p.y, v), p.x), Kit.grain(m, OAK.darkened(0.05), false))
	m.stuff = "cloth"
	m.surf(12, 1, func(u: float, v: float) -> Vector3:  # The same blue inside.
		var p := _over(u, -0.026)
		return Vector3(lerpf(-0.80, 0.80, v), p.y, p.x), Color("2f6f78"))
	var from := m.points.size() - 26  # It is seen from below.
	for k in range(from, m.points.size()):
		m.normals[k] = -m.normals[k]
	for t in range(m.indices.size() - 72, m.indices.size(), 3):
		var was := m.indices[t + 1]
		m.indices[t + 1] = m.indices[t + 2]
		m.indices[t + 2] = was
	m.part(7, "hang")
	for x: float in [-0.50, 0.50]:
		_band(m, range(11).map(func(i: int) -> Vector3:
			var p := _over(i / 10.0, 0.001)
			return Vector3(x, p.y, p.x)), Vector3.UP)
	m.stuff = "brass"
	Kit.slab(m, Vector3(0, RIM + 0.018, ARCH.x + 0.012), Vector3(0.085, 0.085, 0.020), COPPER.lightened(0.05), 4.0, Vector3.ZERO, 10)
	m.part(8, "hang")
	var top := RIM + 0.030 + ARCH.y
	HomeKit.turned(m, Vector3(0, top - 0.030, 0), [[0.0, 0.150], [0.026, 0.150], [0.040, 0.142], [0.044, 0.128], [0.036, 0.116], [0.034, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
		return COPPER.lightened(0.10) if v < 0.75 else Color("2f6f78"), 16)
	var find: Variant = own.get("find")
	if find is String and find in Shelf.FINDS and own.get("made") is String:
		m.keep_shape = true
		_set_in(m, find, own.made, Vector3(0, top + 0.005, 0))
	else:  # A star, as on a chart.
		m.stuff = "brass"
		for i in 8:
			var a := i * PI / 4.0
			var long := 0.102 if i % 2 == 0 else 0.060
			m.quad(Vector3(0, top + 0.018, 0), Vector3(cos(a - 0.32) * long * 0.34, top + 0.007, sin(a - 0.32) * long * 0.34), Vector3(cos(a) * long, top + 0.006, sin(a) * long), Vector3(cos(a + 0.32) * long * 0.34, top + 0.007, sin(a + 0.32) * long * 0.34), HomeKit.BRASS if i % 2 == 0 else COPPER.lightened(0.2), Vector3(0, top - 1.0, 0))
	m.stuff = ""


static var _small := {}  ## Finds drawn with fewer corners, by what they are and what they were mended with.


## The find itself, no wider than the ring it stands in.
static func _set_in(m: MeshKit, find: String, made: String, at: Vector3) -> void:
	var key := find + made
	if not _small.has(key):
		if _small.size() > 12:
			_small.clear()
		_small[key] = Nature.simpler(Better.thinned(Finds.own_mesh(find, made)), 0.034 if find == "ship_compass" else 0.020)
	var mesh: Mesh = _small[key]
	var box := mesh.get_aabb()
	var big := minf(0.25 / maxf(box.size.x, box.size.z), 0.17 / box.size.y)
	var middle := box.get_center()
	var a := mesh.surface_get_arrays(0)
	_put(m, [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_COLOR], a[Mesh.ARRAY_TEX_UV2], a[Mesh.ARRAY_INDEX], a[Mesh.ARRAY_TEX_UV], a[Mesh.ARRAY_CUSTOM0]],
		Transform3D(Basis.from_scale(Vector3.ONE * big), at - Vector3(middle.x, box.position.y, middle.z) * big))


static func _put(m: MeshKit, a: Array, to: Transform3D) -> void:
	var base := m.points.size()
	m.points.append_array(to * (a[0] as PackedVector3Array))
	m.normals.append_array(a[1])
	m.colors.append_array(a[2])
	m.extras.append_array(a[3])
	m.uvs.append_array(a[5])
	for k in a[0].size():
		m.stuffs.append(a[6][k * 2])
	for k: int in a[4]:
		m.indices.append(base + k)


# --- The bed ---------------------------------------------------------------------------------------------------------


static func _canopy_bed(m: MeshKit) -> void:
	_bed(m, {}, true)


static func _canopy_bed_bare(m: MeshKit) -> void:
	_bed(m, {}, false)


const POST := Vector2(0.905, 0.425)  ## Where the posts stand.
const RAIL := 1.92  ## How high the rails round the top are.


static func cloth_color(id: String) -> Color:
	return HomeKit.CORAL if id == "" else HomeKit.CANVAS if id == Pottery.WHITE else Pottery.colour(id)


## A bed as deep as any (HomeKit's, indoors.gd), with four tall posts, a rail round their tops and cloth hung from it. It is
## open to the sky, or nobody would see who sleeps there.
static func _bed(m: MeshKit, own: Dictionary, made: bool) -> void:
	var stripes: Array = own.stripes if own.get("stripes") is Array and not own.stripes.is_empty() else SOME_STRIPES
	var colors := stripes.map(func(s: Variant) -> Color: return cloth_color(str(s)))
	m.stuff = "wood"
	m.part(1, "post")
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var at := Vector3(x * POST.x, 0, z * POST.y)
			m.tube([at, at + Vector3(0, 0.07, 0), at + Vector3(0, 0.15, 0), at + Vector3(0, 0.62, 0), at + Vector3(0, 0.72, 0), at + Vector3(0, 0.82, 0), at + Vector3(0, RAIL + 0.03, 0)], [0.034, 0.052, 0.038, 0.038, 0.050, 0.030, 0.026], HONEY, 7, 6)
			m.ball(at + Vector3(0, RAIL + 0.095, 0), Vector3(0.044, 0.055, 0.044), HONEY.lightened(0.10), 7, 4)
	m.part(2, "lay")
	for z: float in [-0.40, 0.40]:
		m.box(Vector3(0, 0.27, z), Vector3(1.78, 0.13, 0.05), HONEY.darkened(0.06), Vector3.ZERO, 0.004)
	Indoors._board(m, -0.90, 0.92, 0.34, HONEY, 0.78)
	Indoors._board(m, 0.90, 0.52, 0.30, HONEY, 0.78)
	m.part(3, "drape")
	m.stuff = "cloth"
	Indoors._loaf(m, Vector3(-0.01, 0.27, 0), Vector3(1.76, 0.23, 0.78), HomeKit.CANVAS, 5.0, 16, 5)
	m.part(4, "hang")
	HomeKit.cushion(m, Vector3(-0.66, 0.475, 0), Vector3(0.36, 0.13, 0.62), Color("fbf3e2"), colors[0], 0.0, 12)
	if made:
		m.part(5, "drape")
		if own.get("sewn") is String:  # Only what shows round the patchwork.
			_quilt(m, colors, 4)
		else:
			_quilt(m, colors, 9)
		m.surf(2, 14, func(u: float, v: float) -> Vector3:  # The sheet, turned down over it.
			return _on_bed(0.0, v, 0.155, 0.014) + Vector3(-0.012 + u * 0.115, -0.022 * absf(u - 0.35) / 0.65, 0), Color("fbf3e2"), false, true)
	if own.get("sewn") is String:
		m.part(6, "drape")
		_patchwork(m, own.sewn, 0.0 if made else -0.022)
	m.part(7, "post")
	m.stuff = "wood"
	for z: float in [-1.0, 1.0]:
		m.stick(Vector3(-POST.x, RAIL, z * POST.y), Vector3(POST.x, RAIL, z * POST.y), 0.020, HONEY.darkened(0.08), 6)
	for x: float in [-1.0, 1.0]:
		m.stick(Vector3(x * POST.x, RAIL, -POST.y), Vector3(x * POST.x, RAIL, POST.y), 0.020, HONEY.darkened(0.08), 6)
	m.part(8, "drape")
	m.stuff = "cloth"
	_behind(m, colors)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_curtain(m, Vector3(x * (POST.x - 0.075), 0, z * POST.y), colors, 1.0 if x < 0.0 else 0.72)
	for z: float in [-1.0, 1.0]:
		_valance(m, z * (POST.y + 0.022), colors)
	m.stuff = ""


## Which stripe is at `t`, from 0 to 1 across a cloth with each of them `again` times.
static func _stripe(colors: Array, t: float, again := 2) -> Color:
	return colors[posmod(int(floorf(t * colors.size() * again)), colors.size())]


## Gathered at the rail, tied to its post with a cord, and open again under that.
static func _curtain(m: MeshKit, at: Vector3, colors: Array, full: float) -> void:
	const HANGS := [[RAIL + 0.022, 0.052], [RAIL - 0.02, 0.080], [1.62, 0.074], [1.30, 0.056], [1.10, 0.026], [1.05, 0.024], [0.96, 0.050], [0.74, 0.066], [0.60, 0.070]]
	m.surf(10, 8, func(u: float, v: float) -> Vector3:
		var row: Array = HANGS[roundi(v * 8)]
		var fold := 1.0 + (0.20 if roundi(u * 10) % 2 else -0.14)
		var near := smoothstep(1.62, 1.08, row[0]) * (1.0 - smoothstep(1.05, 0.70, row[0]) * 0.4)
		var out: float = row[1] * fold
		return Vector3(at.x + signf(at.x) * 0.030 * near + cos(u * TAU) * out * 1.25 * full, row[0], at.z + sin(u * TAU) * minf(out, 0.052) * 0.95), func(u: float, _v: float, _p: Vector3) -> Color:
			return _stripe(colors, u, 6 / colors.size() if colors.size() < 4 else 1).darkened(0.0 if roundi(u * 10) % 2 else 0.13), true)
	m.tube(range(9).map(func(i: int) -> Vector3: return Vector3(at.x + signf(at.x) * 0.030 + cos(i * PI / 4.0) * 0.042 * full, 1.075 + 0.010 * sin(i * PI / 4.0), at.z + sin(i * PI / 4.0) * 0.034)), range(9).map(func(_i: int) -> float: return 0.011), HomeKit.GOLD, 4, 8)


## A short frill along the rail, cut in scallops, one stripe to each.
static func _valance(m: MeshKit, z: float, colors: Array) -> void:
	var many := 5 if colors.size() % 2 or colors.size() == 4 else 6
	var out := signf(z)
	var long := POST.x - 0.17
	for i in many:
		var color: Color = colors[mini(i, many - 1 - i) % colors.size()] if many % 2 else colors[i % colors.size()]
		m.surf(4, 2, func(u: float, v: float) -> Vector3:
			var x := lerpf(-long, long, (i + u) / many)
			return Vector3(x, RAIL + 0.026 - v * (0.10 + 0.055 * sin(u * PI)), z + out * 0.012 * v * sin(u * PI)), func(_u: float, v: float, _p: Vector3) -> Color: return color.darkened(0.08 * (1.0 - v)))
		m.surf(4, 2, func(u: float, v: float) -> Vector3:
			var x := lerpf(-long, long, (i + 1.0 - u) / many)
			return Vector3(x, RAIL + 0.026 - v * (0.10 + 0.055 * sin(u * PI)), z - out * (0.004 - 0.012 * v * sin(u * PI))), color.darkened(0.16))


## A cloth behind the pillow, from the rail down past the headboard, hung in loose folds.
static func _behind(m: MeshKit, colors: Array) -> void:
	for face: float in [1.0, -1.0]:
		m.surf(20 if face > 0.0 else 10, 2, func(u: float, v: float) -> Vector3:
			var t := u if face > 0.0 else 1.0 - u
			return Vector3(-POST.x + 0.005 + 0.004 * face + 0.013 * sin(t * PI * 10.0) * (0.4 + 0.6 * v), lerpf(RAIL + 0.010, 0.72, v), lerpf(-0.375, 0.375, t)), func(u: float, _v: float, _p: Vector3) -> Color:
				var t := (u if face > 0.0 else 1.0 - u) * 0.999
				return _stripe(colors, t, maxi(1, 5 / colors.size())).darkened(0.05 - 0.07 * sin(t * PI * 10.0)))


const SPREAD := Vector2(1.36, 0.43)  ## How long the quilt is, and half as wide as it lies.


## Where the quilt is, u from its upper edge to the foot and v across: it falls down both sides.
static func _on_bed(u: float, v: float, drop := 0.20, up := 0.0) -> Vector3:
	var t := (v - 0.5) * 2.0
	var over := absf(t)
	var y := 0.505 + 0.030 + up
	var z := t / 0.66 * (SPREAD.y - 0.03)
	if over > 0.66:
		var k := (over - 0.66) / 0.34
		y -= drop * (1.0 - pow(1.0 - k, 1.7)) * (0.55 + 0.45 * k)
		z = signf(t) * (SPREAD.y - 0.03 + (0.045 + up * 0.5) * sqrt(k))
	if u > 0.94:  # Tucked in at the foot.
		y -= 0.05 * (u - 0.94) / 0.06
	return Vector3(0.19 + (u - 0.5) * SPREAD.x, y, z)


## Long soft rolls across the bed in the first colour of the curtains, a stitched line between each, and a pale hem.
static func _quilt(m: MeshKit, colors: Array, rolls: int) -> void:
	var color: Color = colors[0]
	var hem: Color = HomeKit.CREAM if color.get_luminance() < 0.72 else HomeKit.GOLD
	m.surf(rolls * 2, 12, func(u: float, v: float) -> Vector3:
		if rolls < 9 and u > 0.2 and u < 0.9 and absf(v - 0.5) < 0.42:  # Well under the patchwork, or it comes through that when both are drawn with fewer corners.
			return _on_bed(u, v, 0.20) - Vector3(0, 0.035, 0)
		return _on_bed(u, v, 0.20) + Vector3(0, 0.012 if roundi(u * rolls * 2) % 2 else -0.004, 0), func(u: float, v: float, _p: Vector3) -> Color:
			if v < 0.06 or v > 0.94:
				return hem
			return color.lightened(0.05) if roundi(u * rolls * 2) % 2 else color.darkened(0.14), false, true)
	m.surf(4, 3, func(u: float, v: float) -> Vector3:  # The fold at the foot, seen from the end.
		return Vector3(0.866, 0.485 - 0.10 * u, (v - 0.5) * 2.0 * 0.41), color.darkened(0.06))


## The patchwork over the quilt, whose hem still shows. What nobody has sewn on yet is linen.
static func _patchwork(m: MeshKit, sewn: String, up: float) -> void:
	var on := func(x: float, z: float) -> Vector3: return _on_bed(lerpf(0.14, 0.925, x), 0.5 + (z - 0.5) * 0.93, 0.155, 0.014 + up)
	m.surf(5, 12, func(u: float, v: float) -> Vector3: return on.call(u, v), func(_u: float, v: float, _p: Vector3) -> Color: return SewingModels.HEM if v < 0.05 or v > 0.95 else SewingModels.LINEN, false, true)
	for i in sewn.length() / 2:
		var c := SewingModels.cell(i)
		var a: Array = SewingModels._patch(sewn, i, false).duplicate()
		var points: PackedVector3Array = a[0].duplicate()
		var normals: PackedVector3Array = a[1].duplicate()
		for k in points.size():
			var x := (c.x + 0.5 + points[k].x) / SewingModels.SIDE * 0.96 + 0.02
			var z := (c.y + 0.5 + points[k].z) / SewingModels.SIDE * 0.94 + 0.03
			var out: Vector3 = ((on.call(x, z + 0.02) as Vector3) - on.call(x, z - 0.02)).cross((on.call(x + 0.02, z) as Vector3) - on.call(x - 0.02, z)).normalized()
			normals[k] = (out + normals[k] * 0.6).normalized()
			points[k] = on.call(x, z) + out * (points[k].y * 0.45 + 0.004)
		a[0] = points
		a[1] = normals
		var plain := PackedVector2Array()  # As drawn for the blanket on the grass they shine blue in the dark.
		plain.resize(points.size())
		a[3] = plain
		_put(m, a, Transform3D.IDENTITY)
