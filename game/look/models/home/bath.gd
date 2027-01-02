extends RefCounted
## The bath house: a round-cornered pool to get into, a stove that warms it, tiles in the player's own glazes and a roof with
## a wide opening over the water. The rules are in core/bath_house.gd. See FurnitureModels for what these constants mean.

const HEIGHT := {"bath_house": 2.87}
const RISES := {"bath_house": [-2.40, -1.30, -1.30, 0.0]}
const SEATS := {"bath_house": [[Vector3(0.42, SIT, -0.42), 0.0, "floor"], [Vector3(-0.42, SIT, -0.42), 0.0, "floor"], [Vector3(0.84, SIT, 0.0), -PI * 0.5, "floor"], [Vector3(-0.84, SIT, 0.06), PI * 0.5, "floor"]]}
const STEP := {"bath_house": 1.95}  ## How far off somebody can still step into it from. It is wide, and they are glad to jump.
const UNDER := {"bath_house": [1.96, 1.50, 0.72]}
const TOUCH := {"bath_house": [Vector3(0, 0.36, 0), Vector3(-0.7, 0.36, 0.3), Vector3(0.7, 0.36, 0.3), Vector3(0, 0.36, 0.9), Vector3(-1.3, 0.3, 0.6), Vector3(1.3, 0.3, 0.6), Vector3(1.3, 0.3, -0.5), Vector3(-1.5, 0.5, -0.9)]}
const MATTER := {"bath_house": "stone"}
const LAMPS := {"bath_house": [Vector3(-1.30, 0.50, -0.62), 0.62]}  ## The mouth of the stove, once there is one.
const WATER := {"bath_house": LEVEL}

const SIT := -0.27  ## How low somebody sits, so that the water comes to their chest.
const LEVEL := 0.375  ## How high the water is.
const RIM := 0.45
const HALF := Vector2(1.20, 0.82)  ## The water, from the middle to its edges,
const CORNER := 0.52  ## and how round its corners are.
const WIDE := 0.25  ## The rim.
const STOVE := Vector3(-1.62, 0.06, -1.13)
const SPOUT := Vector3(-0.90, 0.56, -0.66)  ## Where the warm water runs in.
const FLUE := Vector3(-1.72, 0, -1.26)
const EAVE := 2.32

const BRICK := Color("c9714f")
const MORTAR := Color("d9c4a2")
const STONE := Color("c9bda6")
const COPPER := Color("b8704a")
const WOOD := Color("a98a66")
const DARK := Color("7f624c")
const REED := Color("cfb273")
const POOL := [Color("55c4c6"), Color("127089")]  ## The water at its edge and in the middle.
## The two colours the tiles are painted in here. BathHouse.colours() says what each becomes.
const FIRST := Color("35619a")
const SECOND := Color("b5dcc0")

static var _own := {}


static func _bath_house_up(m: MeshKit, n: int, of: int) -> void:
	m.keep_shape = true  # Drawn round enough: made rounder, it would be too much for a garden with a good deal else in it.
	match n:
		1: _pool(m, of)
		2: _stove(m, of)
		3: _tiles(m)
		4: _roof(m)
	m.stuff = ""
	m.glow = 0.0


## A point on a round-cornered shape, `u` of the way round it, and which way is out there.
static func _edge(u: float, half: Vector2, corner: float, out := 0.0, y := 0.0) -> Vector3:
	var a := half.x - corner
	var b := half.y - corner
	var bend := corner * PI * 0.5
	var s := fposmod(u, 1.0) * (4.0 * (a + b) + 4.0 * bend)
	var p := Vector2.ZERO
	var way := Vector2.ZERO
	s += a  # Starts in the middle of the front.
	for k in 4:
		var straight := (a if k % 2 == 0 else b) * 2.0
		var out_way: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][k]
		var on_way: Vector2 = [Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1)][k]
		var from: Vector2 = [Vector2(-a, b), Vector2(a, b), Vector2(a, -b), Vector2(-a, -b)][k]
		if s <= straight or k == 3 and s > straight + bend and false:
			way = out_way
			p = from + on_way * s
			break
		s -= straight
		if s <= bend:
			way = out_way.rotated(-s / corner)
			p = from + on_way * straight
			break
		s -= bend
		if k == 3:
			way = Vector2(0, 1)
			p = Vector2(-a + s, b)
	p += way * (corner + out)
	return Vector3(p.x, y, p.y)


static func _at(u: float, out: float, y: float) -> Vector3:
	return _edge(u, HALF, CORNER, out, y)


## One stone or tile of a ring, from `u0` to `u1` round and from `near` to `far` out, with its edges taken off.
static func _slab(m: MeshKit, u0: float, u1: float, near: float, far: float, low: float, high: float, color: Color, gap := 0.007, cut := 0.012) -> void:
	var c := [_at(u0, near, 0), _at(u1, near, 0), _at(u1, far, 0), _at(u0, far, 0)]
	_stone(m, c, low, high, color, gap, cut)


static func _stone(m: MeshKit, corners: Array, low: float, high: float, color: Color, gap := 0.007, cut := 0.012) -> void:
	var middle: Vector3 = (corners[0] + corners[1] + corners[2] + corners[3]) * 0.25
	var wide := corners.map(func(p: Vector3) -> Vector3: return p + (middle - p).normalized() * gap * 1.4)
	var top := wide.map(func(p: Vector3) -> Vector3: return p + (middle - p).normalized() * cut * 1.4 + Vector3(0, high, 0))
	var inside := middle + Vector3(0, low - 0.1, 0)
	m.quad(top[0], top[1], top[2], top[3], color, inside)
	for i in 4:
		var j := (i + 1) % 4
		m.quad(wide[i] + Vector3(0, low, 0), wide[j] + Vector3(0, low, 0), top[j], top[i], color.darkened(0.06), inside)


# --- One: the pool ----------------------------------------------------------------------------------------------------


const ROUND := 28  ## Stones round the rim.


static func _pool(m: MeshKit, of: int) -> void:
	m.part(1, "set")
	m.stuff = "stone"
	m.surf(36, 2, func(u: float, v: float) -> Vector3:
		return _at(-u, lerpf(0.10, 0.62, minf(1.0, v * 2.0)), 0.055 if v < 0.9 else -0.02), STONE.darkened(0.24), false, false)
	if of < 3:  # The tiles lie here later.
		for i in 18:
			var u := (i + 0.10 * sin(i * 7.0)) / 18.0
			var to := (i + 1 + 0.10 * sin((i + 1) * 7.0)) / 18.0 if i < 17 else 1.0
			_slab(m, u, to, WIDE + 0.02, 0.605 + 0.012 * sin(i * 3.0), 0.05, 0.085 + 0.006 * sin(i * 5.0), m.vary(STONE.lerp(Color("b2ab9c"), 0.6 * float(i % 3 == 1)), 0.05), 0.012, 0.014)
	m.part(2, "set")
	m.stuff = "plaster"
	m.surf(36, 1, func(u: float, v: float) -> Vector3: return _at(-u, WIDE - 0.030, lerpf(0.05, RIM - 0.03, v)), MORTAR.darkened(0.08), false, true)
	m.stuff = "clay"
	for row in 3:
		m.part(3 + row, "set")
		for i in 22:
			var u := (i + 0.5 * (row % 2)) / 22.0
			var y := 0.075 + row * 0.112
			_brick(m, u, u + 1.0 / 22.0, y, y + 0.112, m.vary(BRICK, 0.09))
	m.part(6, "lay")
	m.stuff = "smooth"
	m.surf(36, 1, func(u: float, v: float) -> Vector3: return _at(-u, 0.0, lerpf(LEVEL - 0.03, RIM - 0.01, v)), Color("4f8d92"), false, false)
	if of < 3:
		m.stuff = "stone"
		for i in ROUND:
			_slab(m, float(i) / ROUND, float(i + 1) / ROUND, -0.012, WIDE + 0.012, RIM - 0.045, RIM + 0.004 * sin(i * 4.0), m.vary(STONE.lightened(0.10), 0.04), 0.006, 0.016)
	m.part(7, "shape")
	m.stuff = "smooth"
	m.surf(36, 3, func(u: float, v: float) -> Vector3:
		var p := _at(-u, 0.0, 0.0) * v
		return Vector3(p.x, LEVEL + 0.004 * sin(p.x * 7.0 + p.z * 4.0), p.z),
		func(u: float, v: float, _p: Vector3) -> Color:
			return POOL[1].lerp(POOL[0], smoothstep(0.35, 1.0, v + 0.10 * sin(u * TAU * 5.0) * v * (1.0 - v) * 4.0)), true, false)


## The face of a brick on the outside of the wall.
static func _brick(m: MeshKit, u0: float, u1: float, low: float, high: float, color: Color) -> void:
	var g := 0.010 / 7.0
	var back := [_at(u0 + g, WIDE - 0.032, low + 0.008), _at(u1 - g, WIDE - 0.032, low + 0.008), _at(u1 - g, WIDE - 0.032, high - 0.008), _at(u0 + g, WIDE - 0.032, high - 0.008)]
	var e := 0.012 / 7.0
	var front := [_at(u0 + g + e, WIDE, low + 0.018), _at(u1 - g - e, WIDE, low + 0.018), _at(u1 - g - e, WIDE, high - 0.018), _at(u0 + g + e, WIDE, high - 0.018)]
	var inside := _at((u0 + u1) * 0.5, WIDE - 0.2, (low + high) * 0.5)
	m.quad(front[0], front[1], front[2], front[3], color, inside)
	for i in [0, 1, 2, 3]:
		if i == 0:
			continue  # Nobody sees it from below.
		var j: int = (i + 1) % 4
		m.quad(back[i], back[j], front[j], front[i], color.darkened(0.08), inside)


# --- Two: the stove ---------------------------------------------------------------------------------------------------


static func _stove(m: MeshKit, of: int) -> void:
	m.part(1, "set")
	m.stuff = "stone"
	var c := STOVE
	_stone(m, [c + Vector3(-0.34, 0, -0.33), c + Vector3(0.36, 0, -0.33), c + Vector3(0.36, 0, 0.42), c + Vector3(-0.34, 0, 0.42)], -0.06, 0.12, HomeKit.DARK_STONE.lightened(0.08), 0.0, 0.03)
	m.part(2, "shape")
	m.stuff = "clay"
	var rings := [Vector2(0.300, 0.11), Vector2(0.315, 0.20), Vector2(0.305, 0.40), Vector2(0.262, 0.56), Vector2(0.215, 0.62)]
	m.surf(16, 4, func(u: float, v: float) -> Vector3:
		var r: Vector2 = rings[roundi(v * 4.0)]
		return c + Vector3(cos(u * TAU) * r.x, r.y, sin(u * TAU) * r.x), func(_u: float, v: float, _p: Vector3) -> Color: return Color("e2cba6").lerp(Color("cfae84"), 1.0 - v), true)
	m.part(3, "set")
	m.stuff = "clay"
	m.tube(range(9).map(func(i: int) -> Vector3: return c + Vector3(cos(PI * i / 8.0) * 0.125, 0.20 + sin(PI * i / 8.0) * 0.155, 0.300)), range(9).map(func(_i: int) -> float: return 0.036), BRICK, 5, 8)
	m.stuff = "iron"
	m.ball(c + Vector3(0, 0.225, 0.272), Vector3(0.115, 0.125, 0.035), Color("2e2628"), 10, 6)
	m.glow = 1.6
	m.stuff = "coral"
	for i in 3:
		m.ball(c + Vector3(-0.055 + i * 0.055, 0.170 + 0.02 * (i % 2), 0.300), Vector3(0.036, 0.030, 0.020), [Color("ff9b3d"), Color("ffc45c"), Color("f2742e")][i], 5, 3)
	m.glow = 0.0
	m.part(4, "set")
	m.stuff = "brass"
	var pan := [Vector2(0.215, 0.60), Vector2(0.232, 0.64), Vector2(0.232, 0.90), Vector2(0.205, 0.95), Vector2(0.10, 1.00), Vector2(0.0, 1.015)]
	m.surf(16, 5, func(u: float, v: float) -> Vector3:
		var r: Vector2 = pan[roundi(v * 5.0)]
		return c + Vector3(cos(u * TAU) * r.x, r.y, sin(u * TAU) * r.x), func(_u: float, v: float, _p: Vector3) -> Color: return COPPER.lerp(Color("d79a6c"), 0.5 * v), true)
	m.tube(range(13).map(func(i: int) -> Vector3: return c + Vector3(cos(TAU * i / 12.0) * 0.232, 0.70, sin(TAU * i / 12.0) * 0.232)), range(13).map(func(_i: int) -> float: return 0.014), COPPER.darkened(0.18), 3, 12)
	m.ball(c + Vector3(0, 1.035, 0), 0.030, COPPER.lightened(0.15), 7, 5)
	m.part(5, "set")
	m.stuff = "iron"
	var top := 1.42 if of < 4 else 2.74
	m.stick(FLUE + Vector3(0, 0.45, 0), FLUE + Vector3(0, top, 0), 0.055, HomeKit.IRON.lightened(0.05), 8)
	m.tube([FLUE + Vector3(0, top + 0.02, 0), FLUE + Vector3(0, top + 0.05, 0), FLUE + Vector3(0, top + 0.13, 0)], [0.115, 0.110, 0.012], HomeKit.IRON.darkened(0.05), 9, 3)
	m.part(6, "hang")
	m.stuff = "brass"
	var bend := [c + Vector3(0.20, 0.72, 0.10), c + Vector3(0.38, 0.72, 0.22), SPOUT + Vector3(-0.17, 0.155, -0.11), SPOUT + Vector3(-0.05, 0.150, -0.03), SPOUT + Vector3(0.0, 0.09, 0.0), SPOUT]
	m.tube(bend, [0.032, 0.032, 0.032, 0.033, 0.036, 0.044], COPPER.lightened(0.08), 6, 11)
	m.ball(SPOUT + Vector3(-0.17, 0.155, -0.11), Vector3(0.050, 0.050, 0.050), COPPER.darkened(0.12), 7, 5)
	m.stick(SPOUT + Vector3(-0.17, 0.155, -0.11), SPOUT + Vector3(-0.17, 0.235, -0.11), 0.010, COPPER.darkened(0.12), 4)
	m.stick(SPOUT + Vector3(-0.215, 0.235, -0.11), SPOUT + Vector3(-0.125, 0.235, -0.11), 0.014, HomeKit.CORAL, 5)
	m.part(7, "shape")
	m.stuff = "smooth"
	m.tube([SPOUT, SPOUT + Vector3(0.004, -0.10, 0.004), SPOUT + Vector3(0.006, LEVEL - SPOUT.y, 0.006)], [0.030, 0.024, 0.036], Color("d8f4f2"), 6, 3)
	for r: float in [0.12]:  # Where it falls in.
		m.tube(range(13).map(func(i: int) -> Vector3: return Vector3(SPOUT.x + 0.01 + cos(TAU * i / 12.0) * r, LEVEL + 0.004, SPOUT.z + 0.01 + sin(TAU * i / 12.0) * r)), range(13).map(func(_i: int) -> float: return 0.009), Color("e6f8f5"), 3, 12)


# --- Three: the tiles -------------------------------------------------------------------------------------------------


## Round the rim in turn, down to the water, and over the ground like a board for a game.
static func _tiles(m: MeshKit) -> void:
	m.stuff = "smooth"
	for part in 2:
		m.part(1 + part, "lay")
		for i in range(part * 14, (part + 1) * 14):
			_slab(m, float(i) / ROUND, float(i + 1) / ROUND, -0.014, WIDE + 0.016, RIM - 0.045, RIM + 0.018, m.vary(FIRST if i % 2 == 0 else SECOND, 0.05), 0.005, 0.014)
	for row in 2:
		m.part(3 + row, "lay")
		for i in 28:
			var near := WIDE + 0.018 + row * 0.172
			_slab(m, float(i) / 28.0, float(i + 1) / 28.0, near, near + 0.172, 0.05, 0.092, m.vary(SECOND if (i + row) % 2 == 0 else FIRST, 0.05), 0.006, 0.012)
	m.part(5, "lay")
	for i in ROUND * 2:  # A thin line of them stands over the water.
		var u := float(i) / ROUND * 0.5
		m.quad(_at(u + 0.0006, -0.010, LEVEL - 0.01), _at(u + 0.5 / ROUND - 0.0006, -0.010, LEVEL - 0.01), _at(u + 0.5 / ROUND - 0.0006, -0.010, RIM - 0.035), _at(u + 0.0006, -0.010, RIM - 0.035), (SECOND if i % 2 == 0 else FIRST).darkened(0.05), _at(u, 0.3, LEVEL))


# --- Four: the roof ---------------------------------------------------------------------------------------------------


const OUTER := Vector2(1.94, 1.32)  ## The ragged edge of the reeds reaches a little further, and still lies over its own tiles.


static func _over(u: float, k: float, y := 0.0) -> Vector3:
	var a := _edge(u, OUTER, 0.62) + Vector3(0, 0, -0.12)
	var b := _edge(u, Vector2(1.36, 0.86), 0.70) + Vector3(0, 0, 0.08)  # Further forward than the roof, so that whoever sits at the back is seen.
	return a.lerp(b, k) + Vector3(0, y + lerpf(EAVE, 2.62, k), 0)


static func _roof(m: MeshKit) -> void:
	m.stuff = "wood"
	var posts := [Vector3(1.66, 0, 1.06), Vector3(1.66, 0, -1.18), Vector3(-1.66, 0, 1.06), Vector3(-1.22, 0, -1.36)]
	for i in 4:
		m.part(1 + i / 2, "post")
		var p: Vector3 = posts[i]
		m.stick(p, Vector3(p.x, EAVE + 0.08, p.z), 0.072, m.vary(DARK, 0.04), 7)
		m.stuff = "stone"
		m.ball(p + Vector3(0, 0.05, 0), Vector3(0.135, 0.09, 0.135), HomeKit.STONE, 8, 3)
		m.stuff = "wood"
		for s: float in [-1.0, 1.0]:
			m.stick(Vector3(p.x, EAVE - 0.32, p.z), Vector3(p.x - s * 0.24 * float(s == signf(p.x)), EAVE + 0.04, p.z - 0.24 * signf(p.z) * float(s != signf(p.x))), 0.034, WOOD, 4)
	m.part(3, "lay")
	m.tube(range(19).map(func(i: int) -> Vector3: return _over(i / 18.0, 0.30, -0.045)), range(19).map(func(_i: int) -> float: return 0.055), DARK, 3, 18)
	for i in 10:
		m.stick(_over((i + 0.5) / 10.0, 0.04, -0.02), _over((i + 0.5) / 10.0, 0.97, -0.02), 0.028, WOOD, 3)
	m.stuff = "straw"
	for row in 2:
		m.part(4 + row, "lay")
		var low := row * 0.42 - 0.04
		var high := minf(low + 0.60, 0.99)
		m.surf(42, 3, func(u: float, v: float) -> Vector3:
			var j := roundi(v * 3.0)  # Down the inside, over the thick edge and up the outside.
			var ragged := 0.030 * sin(u * TAU * 13.0 + row * 2.0) + 0.020 * sin(u * TAU * 19.0) if j in [1, 2] else 0.0
			return _over(-u, [high, low + ragged, low + ragged * 0.5, high][j], [0.0, 0.0, 0.135, 0.060 + 0.03 * row][j]),
			func(u: float, v: float, _p: Vector3) -> Color: return REED.darkened(0.34) if v < 0.5 else REED.lerp(Color("b48c45"), 0.45 * absf(sin(u * TAU * 15.0 + row)) + 0.18 * absf(sin(u * TAU * 5.0))), true, true)
	m.part(6, "rope")
	m.tube(range(25).map(func(i: int) -> Vector3: return _over(i / 24.0, 0.985, 0.055)), range(25).map(func(_i: int) -> float: return 0.070), REED.darkened(0.14), 4, 24)
	m.stuff = "rope"
	for i in 6:
		var at := _over((i + 0.5) / 6.0, 0.985, 0.055)
		var out := (at * Vector3(1, 0, 1)).normalized()
		m.tube(range(7).map(func(k: int) -> Vector3: return at + out * cos(k * TAU / 6.0) * 0.080 + Vector3(0, sin(k * TAU / 6.0) * 0.080, 0)), range(7).map(func(_k: int) -> float: return 0.019), HomeKit.CORAL, 3, 6)


# --- In the player's own colours --------------------------------------------------------------------------------------


static func own_look(thing: Dictionary) -> String:
	return BathHouse.key(thing)


## What each colour in the drawing becomes: the tiles their glazes, and the water something paler if it is milky.
static func _colours(own: String) -> Dictionary:
	var out := {}
	var tiles := own.get_slice("|", 0).split(",", false)
	if not tiles.is_empty():
		var one := WareModels.about(tiles[0].get_slice("/", 0), tiles[0].get_slice("/", 1))
		out[FIRST] = Color(one.coat)
		out[SECOND] = Color(one.thin) if Color(one.thin).get_luminance() > Color(one.coat).get_luminance() + 0.06 else Color(one.coat).lightened(0.30)
		if tiles.size() > 1:
			out[SECOND] = Color(WareModels.about(tiles[1].get_slice("/", 0), tiles[1].get_slice("/", 1)).coat)
		out[BRICK] = TwoShades.beside(out[FIRST])  # The wall goes with its tiles.
		out[COPPER] = COPPER  # So near to brick that it has to be told apart.
	var milky := own.get_slice("|", 1)
	if milky != "":
		var hint := Color("a9d3da")
		if ":" in milky:
			hint = Color(Wardrobe.dyes().get(milky.get_slice(":", 1), "a9d3da"))
		for i in 5:
			var k := i / 4.0
			out[POOL[1].lerp(POOL[0], k)] = Color("f4f3ec").lerp(hint, 0.34 - 0.22 * k)
	return out


## One for each look there is at home, drawn over the copy that was made better.
static func own_mesh(id: String, own: String) -> ArrayMesh:
	var to := _colours(own)
	return Better.repainted(ObjectModels.get_mesh(id), func(colors: PackedColorArray) -> void:
		for i in colors.size():
			var c := colors[i]
			var best := 0.0
			var is_from := Color.WHITE
			for from: Color in to:
				if _like(c, from) > best:
					best = _like(c, from)
					is_from = from
			if best > 0.0:
				var new: Color = to[is_from] * minf(maxf(c.r, maxf(c.g, c.b)) / maxf(is_from.r, maxf(is_from.g, is_from.b)), 1.2)
				colors[i] = Color(lerpf(c.r, new.r, best), lerpf(c.g, new.g, best), lerpf(c.b, new.b, best), c.a))


static func _like(c: Color, from: Color) -> float:
	var top := maxf(c.r, maxf(c.g, c.b))
	if top <= 0.0:
		return 0.0
	return 1.0 - smoothstep(0.09, 0.13, (Vector3(c.r, c.g, c.b) / top).distance_to(Vector3(from.r, from.g, from.b) / maxf(from.r, maxf(from.g, from.b))))


## Three sheets of it over the water, one behind another. play/home/bath.gd turns them towards whoever looks.
static func steam() -> ArrayMesh:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for p: Array in [[Vector3(-0.40, 0.98, -0.45), 0.80, 0.70, 0.9], [Vector3(0.55, 0.88, -0.10), 0.70, 0.62, 0.8], [Vector3(-0.10, 0.76, 0.40), 0.85, 0.42, 0.6]]:
		var k := points.size()
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			points.append(p[0] + Vector3(c.x * p[1], c.y * p[2], 0))
			colors.append(Color(0, p[3], fposmod(k * 0.23 + 0.1, 1.0)))
			uvs.append(Vector2(c.x * 0.5 + 0.5, 0.5 - c.y * 0.5))
		indices.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
	return BathModels._sheet(points, colors, indices, uvs)
