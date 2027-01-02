class_name TableModels
extends RefCounted
## What lies on a table while a game is on (play/table): tiles, a sowing board and its shells, cards and dominoes. Everything
## is as large as it would be in a hand. Flat things lie on y = 0.

const R := 0.070  ## From the middle of a tile to a corner.
const TILE := 0.020  ## How thick it is.
const INKS := {"w": Color("2a9fa8"), "g": Color("5f9a4c"), "s": Color("ecca8c")}
const CARD := Vector3(0.084, 0.005, 0.112)
const DOMINO := Vector3(0.076, 0.014, 0.038)  ## The smaller half lies on -x.
const PIT := [Vector2(0.037, 0.046), Vector2(0.042, 0.100)]  ## A hollow of the sowing board, and a bowl at its end.
const SHELLS := [Color("f6e7d4"), Color("ea8a70"), Color("f4bcae"), Color("a9d2cd")]

static var _kept := {}


static func once(key: String, make: Callable) -> Mesh:
	if not _kept.has(key):
		_kept[key] = make.call()
	return _kept[key]


static func _drawn(seed_: int, draw: Callable) -> ArrayMesh:
	var m := MeshKit.new(seed_)
	draw.call(m)
	return m.mesh()


# --- Island tiles ---------------------------------------------------------------------------------------------------------


static func corner(i: int, far := 1.0) -> Vector3:
	return Vector3(cos(i * TAU / 6.0 + PI / 6.0), 0, sin(i * TAU / 6.0 + PI / 6.0)) * R * far


static func cell_at(c: Vector2i) -> Vector3:
	return Vector3(R * sqrt(3.0) * (c.x + c.y * 0.5), 0, R * 1.5 * c.y)


static func tile(what: String) -> Mesh:
	return once("tile " + what, func() -> ArrayMesh: return _drawn(3, func(m: MeshKit) -> void: _tile(m, what)))


static func _tile(m: MeshKit, what: String, at := Vector3.ZERO, with_rim := true) -> void:
	var before := m.xf
	m.xf = before * Transform3D(Basis.IDENTITY, at)
	m.keep_shape = true
	m.stuff = "clay"
	var mid := IslandTiles.middle(what)
	var up := Vector3(0, TILE, 0)
	var down := Vector3(0, 0.0045, 0)  # The water lies a little lower.
	var under := func(kind: String) -> Vector3: return up - down if kind == "w" else up
	for i in 6:
		var k := what[i]
		var a := corner(i, 0.965)
		var b := corner(i + 1, 0.965)
		var c: Color = m.vary(INKS[k], 0.03)
		var far := 0.56
		# The side, as far in as the middle begins. Beside another of the same kind it runs on without an end.
		m.quad(a * far + under.call(k), a + under.call(k), b + under.call(k), b * far + under.call(k), c, Vector3.ZERO)
		m.quad(up * 0.0 + under.call(mid), a * far + under.call(mid), (a + b) * 0.5 * far + under.call(mid), b * far + under.call(mid), m.vary(INKS[mid], 0.03), Vector3.ZERO)
		if k != mid and (k == "w" or mid == "w"):  # A bank between them.
			m.quad(a * far + up - down, b * far + up - down, b * far + up, a * far + up, INKS["s"].darkened(0.12), Vector3.ZERO if k == "w" else (a + b) * 2.0)
		if with_rim:
			m.quad(a + under.call(k), b + under.call(k), b, a, HomeKit.CREAM, Vector3(0, 0.005, 0))
	for i in 6:
		var k := what[i]
		var way := (corner(i) + corner(i + 1)) * 0.5
		if k == "g" and (i % 2 == 0 or mid != "g"):
			_bush(m, way * 0.76 + up, 0.9 + 0.2 * m.rng.randf())
		elif k == "s" and i % 2 == 1:
			m.ball(way * 0.72 + corner(i) * 0.12 + up + Vector3(0, 0.002, 0), Vector3(0.0065, 0.0045, 0.0055), SHELLS[1 + i % 3], 8, 5)
		elif k == "w" and i % 2 == 0:
			_ripple(m, way * 0.70 + up - down, atan2(way.x, way.z))
	var on := IslandTiles.on_it(what)
	if on != "":
		_special(m, on, up if mid != "w" else up - down)
	elif mid == "g":
		for i in 3:
			_bush(m, Basis(Vector3.UP, i * TAU / 3.0 + what.hash() % 7) * Vector3(0.018, 0, 0) + up, 0.8 + 0.3 * m.rng.randf())
	elif mid == "w":
		_ripple(m, Vector3(0.006, 0, 0) + up - down, 0.4)
	m.stuff = ""
	m.keep_shape = false
	m.xf = before


static func _bush(m: MeshKit, at: Vector3, size: float) -> void:
	m.stick(at, at + Vector3(0, 0.014, 0) * size, 0.0026 * size, HomeKit.DARK_WOOD, 5)
	m.ball(at + Vector3(0, 0.022, 0) * size, Vector3(0.0125, 0.0135, 0.0125) * size, m.vary(Color("3f7d40"), 0.06), 9, 6)


static func _ripple(m: MeshKit, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	m.tube([at + turn * Vector3(-0.012, 0.0006, 0), at + turn * Vector3(0, 0.0006, 0.004), at + turn * Vector3(0.012, 0.0006, 0)], [0.0010, 0.0016, 0.0010], Color("c9eeea"), 5, 6)


static func _special(m: MeshKit, what: String, at: Vector3) -> void:
	match what:
		"driftwood":
			m.stuff = "wood"
			m.tube([at + Vector3(-0.030, 0.005, 0.006), at + Vector3(0, 0.007, -0.002), at + Vector3(0.028, 0.006, 0.008)], [0.004, 0.0062, 0.003], HomeKit.PALE_WOOD, 7, 6)
			m.tube([at + Vector3(0.006, 0.007, 0), at + Vector3(0.016, 0.018, -0.008)], [0.0036, 0.0018], HomeKit.PALE_WOOD, 6, 3)
		"cafe":
			m.stuff = "clay"
			m.box(at + Vector3(0, 0.012, 0), Vector3(0.040, 0.024, 0.030), HomeKit.CREAM, Vector3.ZERO, 0.0)
			for s: float in [-1.0, 1.0]:
				m.box(at + Vector3(0, 0.029, s * 0.0085), Vector3(0.046, 0.004, 0.023), Color("3f8a8c"), Vector3(s * 0.62, 0, 0), 0.0)
			m.box(at + Vector3(-0.007, 0.009, 0.0152), Vector3(0.010, 0.018, 0.002), HomeKit.CORAL, Vector3.ZERO, 0.0)
			m.box(at + Vector3(0.0, 0.021, 0.021), Vector3(0.038, 0.0018, 0.012), HomeKit.CORAL, Vector3(0.35, 0, 0), 0.0)
			m.box(at + Vector3(0.010, 0.013, 0.0152), Vector3(0.011, 0.009, 0.002), Color("ffd98a"), Vector3.ZERO, 0.0)
		"fire":
			for i in 7:
				var a := i * TAU / 7.0
				m.ball(at + Vector3(cos(a) * 0.019, 0.003, sin(a) * 0.019), Vector3(0.006, 0.005, 0.006), m.vary(HomeKit.STONE, 0.08), 7, 5)
			for i in 3:
				var w := Basis(Vector3.UP, i * TAU / 3.0) * Vector3(0.013, 0, 0)
				m.stick(at + w + Vector3(0, 0.002, 0), at + Vector3(0, 0.014, 0), 0.0025, HomeKit.DARK_WOOD, 5)
			m.glow = 0.9
			m.ball(at + Vector3(0, 0.014, 0), Vector3(0.008, 0.014, 0.008), Color("f08a3c"), 8, 6)
			m.ball(at + Vector3(0, 0.012, 0.003), Vector3(0.005, 0.009, 0.006), Color("ffd070"), 7, 5)
			m.glow = 0.0
		"signpost":
			m.stuff = "wood"
			m.stick(at, at + Vector3(0, 0.040, 0), 0.0028, HomeKit.DARK_WOOD, 6)
			m.box(at + Vector3(0.008, 0.034, 0.002), Vector3(0.028, 0.008, 0.003), HomeKit.PALE_WOOD, Vector3(0, 0.3, 0), 0.0)
			m.box(at + Vector3(-0.007, 0.024, 0.002), Vector3(0.024, 0.008, 0.003), HomeKit.CORAL, Vector3(0, -0.4, 0), 0.0)
			for i in 3:
				_bush(m, at + Basis(Vector3.UP, i * 2.1 + 0.5) * Vector3(0.024, 0, 0), 0.8)
		"kayak":
			m.stuff = "clay"
			m.tube([at + Vector3(-0.030, 0.006, 0), at + Vector3(-0.015, 0.004, 0), at + Vector3(0.015, 0.004, 0), at + Vector3(0.030, 0.006, 0)], [0.001, 0.0072, 0.0072, 0.001], HomeKit.CORAL, 9, 12)
			m.ball(at + Vector3(0, 0.0085, 0), Vector3(0.009, 0.0035, 0.0048), HomeKit.DARK_WOOD, 9, 4)
			m.stick(at + Vector3(-0.004, 0.013, -0.018), at + Vector3(0.006, 0.012, 0.018), 0.0012, HomeKit.PALE_WOOD, 5)
		"lilies":
			for i in 4:
				var p := at + Basis(Vector3.UP, i * 1.7) * Vector3(0.010 + 0.005 * i, 0.001, 0)
				m.ball(p, Vector3(0.0095, 0.0012, 0.0085), m.vary(Color("5f9a4c"), 0.05), 9, 4)
			for i in 6:
				m.ball(at + Vector3(-0.004, 0.005, 0.004) + Basis(Vector3.UP, i * TAU / 6.0) * Vector3(0.0045, 0, 0), Vector3(0.0036, 0.0036, 0.0022), Color("f4bcae"), 6, 4)
		"rocks":
			m.stuff = "stone"
			for p: Array in [[Vector3(-0.008, 0.008, 0.002), 0.014], [Vector3(0.012, 0.006, 0.006), 0.010], [Vector3(0.004, 0.004, -0.014), 0.008]]:
				m.ball(at + p[0], Vector3(p[1], p[1] * 1.3, p[1] * 0.9), m.vary(Color("8a8f98"), 0.05), 9, 6, 0.12)
		"washing":
			m.stuff = "wood"
			for s: float in [-1.0, 1.0]:
				m.stick(at + Vector3(s * 0.027, 0, 0), at + Vector3(s * 0.027, 0.034, 0), 0.0022, HomeKit.WOOD, 5)
			m.stick(at + Vector3(-0.027, 0.032, 0), at + Vector3(0.027, 0.032, 0), 0.0008, HomeKit.ROPE, 4)
			m.stuff = "cloth"
			for i in 4:
				m.box(at + Vector3(-0.018 + i * 0.012, 0.0245 + 0.001 * (i % 2), 0.0005), Vector3(0.0098, 0.015 - 0.003 * (i % 2), 0.0014), [HomeKit.CORAL, HomeKit.CANVAS, HomeKit.GOLD, HomeKit.SEA][i], Vector3.ZERO, 0.0)
		"flowers":
			for i in 9:
				var p := at + Basis(Vector3.UP, i * 2.4) * Vector3(0.007 * sqrt(i + 0.4), 0, 0)
				m.stick(p, p + Vector3(0, 0.009, 0), 0.0008, Color("4d8a46"), 4)
				m.ball(p + Vector3(0, 0.011, 0), Vector3(0.0052, 0.0038, 0.0052), [HomeKit.CORAL, HomeKit.GOLD, Color("f4bcae"), Color("b58ad0")][i % 4], 7, 4)
	m.stuff = "clay"


## A light line round where a tile fits.
static func mark() -> Mesh:
	return once("mark", func() -> ArrayMesh: return _drawn(5, func(m: MeshKit) -> void:
		m.glow = 1.0
		for i in 6:
			m.stick(corner(i, 0.90) + Vector3(0, 0.003, 0), corner(i + 1, 0.90) + Vector3(0, 0.003, 0), 0.0036, Color("fff0b0"), 6)))


## A whole island on a turned wooden foot, for a shelf or a table at home: one drawing, without who lives on it.
static func isle(what: String) -> ArrayMesh:
	var all := IslandTiles.unfolded(what)
	if all.is_empty():
		all = {"l": [], "z": []}
	var m := MeshKit.new(7)
	m.xf = Transform3D(Basis.from_scale(Vector3.ONE * LARGER), Vector3.ZERO)
	stand(m)
	m.xf = Transform3D(Basis.from_scale(Vector3.ONE * LARGER), Vector3.ZERO)
	for c in all.l.size():
		_tile(m, all.l[c], cell_at(IslandTiles.cells[c]) + Vector3(0, FOOT, 0), c not in range(7, 12))
	var out := m.mesh()
	if not all.z.is_empty():
		var kinds: Array = all.z.map(func(z: Array) -> String: return z[1])
		var who: Array = range(kinds.size()).filter(func(i: int) -> bool: return kinds.find(kinds[i]) == i).map(func(i: int) -> Array: return all.z[i])
		out = _with_dwellers(out, all.l, who.slice(0, MOST_DWELLERS))
	return Better.thinned(out)


const MOST_DWELLERS := 3  ## In the small one at home. Each is as much to draw as half the island.


## All in one piece, as everything at home is. They keep still, so what they bend with is left out.
static func _with_dwellers(mesh: ArrayMesh, l: Array, who: Array) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	for z: Array in who:
		var one := dweller(z[1], -0.5)
		var theirs: Array = Better.parts_of(one.mesh)[0]
		var tile: String = l[z[0]]
		var on := cell_at(IslandTiles.cells[z[0]]) + (Vector3(0.020, 0, 0.016) if IslandTiles.on_it(tile) != "" else Vector3.ZERO)
		on.y = FOOT + TILE - (0.007 if IslandTiles.middle(tile) == "w" else 0.0)
		var xf: Transform3D = Transform3D(Basis.from_scale(Vector3.ONE * LARGER), on * LARGER) * (one.xf as Transform3D)
		var turn := xf.basis.orthonormalized()
		var first: int = arrays[Mesh.ARRAY_VERTEX].size()
		var at: PackedVector3Array = theirs[Mesh.ARRAY_VERTEX]
		var up: PackedVector3Array = theirs[Mesh.ARRAY_NORMAL]
		var along: PackedFloat32Array = theirs[Mesh.ARRAY_TANGENT]
		var corners: PackedInt32Array = theirs[Mesh.ARRAY_INDEX]
		for i in at.size():
			at[i] = xf * at[i]
			up[i] = turn * up[i]
			var a := turn * Vector3(along[i * 4], along[i * 4 + 1], along[i * 4 + 2])
			along[i * 4] = a.x
			along[i * 4 + 1] = a.y
			along[i * 4 + 2] = a.z
		for i in corners.size():
			corners[i] += first
		theirs[Mesh.ARRAY_VERTEX] = at
		theirs[Mesh.ARRAY_NORMAL] = up
		theirs[Mesh.ARRAY_TANGENT] = along
		theirs[Mesh.ARRAY_INDEX] = corners
		for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_INDEX]:
			var both: Variant = arrays[slot]
			both.append_array(theirs[slot])
			arrays[slot] = both
	return Better.build(arrays, {})


const FOOT := 0.062  ## How high the tiles lie on it.
const LARGER := 1.35  ## At home it is seen from further off.


static func stand(m: MeshKit) -> void:
	m.stuff = "wood"
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.17], [0.012, 0.185], [0.028, 0.150], [0.036, 0.20], [0.040, 0.335], [0.050, 0.350], [0.061, 0.345], [0.061, 0.0]], HomeKit.WOOD, 36)
	m.stuff = ""


## How an animal stands on a tile: {mesh, xf}. All of them are about as large as a tile, whatever they are in life.
static func dweller(id: String, turn := 0.0) -> Dictionary:
	var mesh: Mesh = Skins.mesh(id, 0)
	var box := mesh.get_aabb()
	var size := minf(0.078 / maxf(box.size.x, box.size.z), 0.072 / box.size.y)
	var middle := box.get_center()
	return {"mesh": mesh, "xf": Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Basis(Vector3.UP, turn) * Vector3(-middle.x, -box.position.y, -middle.z) * size)}


# --- Shell sowing -----------------------------------------------------------------------------------------------------------


const BOARD_TOP := 0.038


## The middle of a hollow. `side` 0 is the one before the player, who sees theirs from left to right. 6 is a bowl.
static func pit(side: int, i: int) -> Vector3:
	var out := Vector3(0.325, BOARD_TOP, 0.0) if i == 6 else Vector3(-0.215 + i * 0.086, BOARD_TOP, 0.062)
	return out if side == 0 else Vector3(-out.x, out.y, -out.z)


static func board() -> Mesh:
	return once("board", func() -> ArrayMesh: return _drawn(6, func(m: MeshKit) -> void:
		m.keep_shape = true
		m.stuff = "wood"
		var far := [0.97, 1.0, 1.0, 0.98, 0.94, 0.6, 0.3, 0.0]
		var high := [0.0, 0.005, 0.028, 0.036, BOARD_TOP, BOARD_TOP, BOARD_TOP, BOARD_TOP]
		m.surf(44, 7, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var k := pow(pow(absf(cos(a)), 5.0) + pow(absf(sin(a)), 5.0), -0.2)
			var i := roundi(v * 7)
			return Vector3(cos(a) * k * 0.40 * far[i], high[i], sin(a) * k * 0.155 * far[i]), Color("c0905c"), true)
		m.stuff = "clay"
		for side in 2:
			for i in 7:
				var at := pit(side, i)
				var wide: Vector2 = PIT[int(i == 6)]
				var c: Color = [Color("2f8f94"), Color("e9b44c")][1 - side]
				m.surf(22, 5, func(u: float, v: float) -> Vector3:
					return at + Vector3(cos(u * TAU) * wide.x * (1.0 - v), 0.003 - 0.0015 * sin(v * PI * 0.5), sin(u * TAU) * wide.y * (1.0 - v)), func(_u: float, v: float, _p: Vector3) -> Color: return c.lightened(0.15).lerp(c.darkened(0.45), smoothstep(0.0, 0.5, v)), true)
		m.stuff = ""
		m.keep_shape = false))


static func shell(kind: int) -> Mesh:
	return once("shell %d" % kind, func() -> ArrayMesh: return _drawn(8 + kind, func(m: MeshKit) -> void:
		var c: Color = SHELLS[kind % SHELLS.size()]
		_shell(m, Vector3(0, 0.004, 0), c, 1.0)))


static func _shell(m: MeshKit, at: Vector3, c: Color, size: float) -> void:
	m.stuff = "clay"
	m.ball(at, Vector3(0.0125, 0.0085, 0.0105) * size, c, 10, 6)
	m.ball(at + Vector3(0.0085, 0.002, 0.002) * size, Vector3(0.0065, 0.0055, 0.0055) * size, c.darkened(0.16), 8, 5)
	m.stuff = ""


# --- Cards ------------------------------------------------------------------------------------------------------------------


static func _slab(m: MeshKit, size: Vector3, round_: float, c: Variant) -> void:
	var half := Vector2(size.x, size.z) * 0.5
	m.surf(28, 5, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var p := Vector2(cos(a), sin(a))
		var k := pow(pow(absf(p.x), round_) + pow(absf(p.y), round_), -1.0 / round_)
		var i := roundi(v * 5)
		var r: float = [0.97, 1.0, 1.0, 0.965, 0.60, 0.0][i]
		return Vector3(p.x * k * half.x * r, [0.0, size.y * 0.2, size.y * 0.75, size.y, size.y, size.y][i], p.y * k * half.y * r), c, true)


## One that lies with its back up. Turned over, it has a cream face for a picture.
static func card(fishes := false) -> Mesh:
	return once("card %s" % fishes, func() -> ArrayMesh: return _drawn(11, func(m: MeshKit) -> void:
		m.keep_shape = true
		m.stuff = "clay"
		var c := Color("2f7f96") if fishes else HomeKit.CORAL
		_slab(m, CARD, 7.0, func(_u: float, v: float, _p: Vector3) -> Color: return HomeKit.CREAM if v < 0.72 else c)
		var top := Vector3(0, CARD.y, 0)
		if fishes:  # Waves.
			for row in 5:
				var line := []
				for i in 9:
					line.append(top + Vector3(-0.030 + i * 0.0075, 0.0004, -0.036 + row * 0.018 + 0.004 * sin(i * PI * 0.5)))
				m.tube(line, line.map(func(_p: Vector3) -> float: return 0.0011), Color("a9dcd6"), 4, 20)
		else:  # A shell.
			for i in 7:
				var a := lerpf(-1.2, 1.2, i / 6.0)
				var tip := Vector3(sin(a) * 0.028, 0, -cos(a) * 0.030 + 0.014)
				m.tube([top + Vector3(0, 0.0003, 0.018), top + tip + Vector3(0, 0.0003, 0)], [0.0012, 0.0030], Color("f8d9b8"), 5, 3)
		m.stuff = ""
		m.keep_shape = false
		var h := Vector2(CARD.x, CARD.z) * 0.47
		m.quad(Vector3(-h.x, -0.0002, -h.y), Vector3(h.x, -0.0002, -h.y), Vector3(h.x, -0.0002, h.y), Vector3(-h.x, -0.0002, h.y), Color("fbf3e0"), Vector3(0, 0.01, 0))))


## The same seen from behind by whoever doesn't hold them: some cards side by side, upright.
static func backs(n: int, fishes: bool) -> Mesh:
	return once("backs %d %s" % [n, fishes], func() -> ArrayMesh: return _drawn(12, func(m: MeshKit) -> void:
		var c := Color("2f7f96") if fishes else Color("f1e2c4")
		var size := Vector3(0.046, 0.062, 0.004) if fishes else Vector3(0.026, 0.050, 0.012)
		var step := minf(0.030 if fishes else 0.031, 0.26 / maxf(n, 1))
		for i in n:
			var x := (i - (n - 1) * 0.5) * step
			m.box(Vector3(x, size.y * 0.5 + 0.002, 0.0012 * (i % 2)), size, c, Vector3(-0.12, 0, -x * 0.7), 0.0)
			if fishes:
				m.box(Vector3(x, size.y * 0.5 + 0.002, -0.0022 + 0.0012 * (i % 2)), size * Vector3(0.72, 0.78, 0.9), Color("a9dcd6"), Vector3(-0.12, 0, -x * 0.7), 0.0)))


# --- Dominoes -----------------------------------------------------------------------------------------------------------------


const DOTS := {0: [], 1: [[0, 0]], 2: [[-1, -1], [1, 1]], 3: [[-1, -1], [0, 0], [1, 1]], 4: [[-1, -1], [1, 1], [-1, 1], [1, -1]], 5: [[-1, -1], [1, 1], [-1, 1], [1, -1], [0, 0]], 6: [[-1, -1], [1, 1], [-1, 1], [1, -1], [-1, 0], [1, 0]]}
## Each number has a colour of its own as well, so that nobody has to count.
const DOT_INKS := [Color.WHITE, Color("d9694a"), Color("2f7f96"), Color("6f8f45"), Color("8a5a78"), Color("c9862b"), Color("35506e")]


static func domino(which: int) -> Mesh:
	return once("domino %d" % which, func() -> ArrayMesh: return _drawn(13, func(m: MeshKit) -> void:
		m.keep_shape = true
		m.stuff = "clay"
		_slab(m, DOMINO, 6.0, Color("fbf1dc"))
		var top := Vector3(0, DOMINO.y, 0)
		m.stick(top + Vector3(0, 0.0002, -0.014), top + Vector3(0, 0.0002, 0.014), 0.0012, HomeKit.BRASS, 5)
		for side in 2:
			var n: int = [which / 10, which % 10][side]
			for d: Array in DOTS[n]:
				m.ball(top + Vector3((side * 2 - 1) * 0.0185 + d[1] * 0.0100, 0.0012, d[0] * 0.0100), Vector3(0.0044, 0.0026, 0.0040), DOT_INKS[n], 8, 5)
		m.keep_shape = false
		m.stuff = ""))


## The ones that lie face down, loosely, as many as there are.
static func heap(n: int, fishes := false) -> Mesh:
	return once("heap %d %s" % [n, fishes], func() -> ArrayMesh: return _drawn(14, func(m: MeshKit) -> void:
		m.stuff = "clay"
		for i in n:
			if fishes:  # Spread out in the round, like things in a pool.
				var at := Basis(Vector3.UP, i * 2.4) * Vector3(0.024 * sqrt(i + 0.3), 0.003 + 0.0011 * i, 0)
				m.box(at, Vector3(0.060, 0.003, 0.080), Color("2f7f96").lerp(Color("3c9aa8"), m.rng.randf()), Vector3(0, i * 1.9, 0), 0.0)
				m.box(at + Vector3(0, 0.0012, 0), Vector3(0.044, 0.003, 0.062), Color("a9dcd6"), Vector3(0, i * 1.9, 0), 0.0)
			else:
				var at := Vector3((i % 3 - 1) * 0.034, 0.007 + (i / 9) * 0.014, (i / 3 % 3 - 1) * 0.042)
				m.box(at, Vector3(0.030, 0.012, 0.036), m.vary(Color("3c8796"), 0.05), Vector3(0, 0.12 * sin(i * 3.7), 0), 0.0)
		m.stuff = ""))


## A wooden box with a shell on its lid. The games are in it.
static func box() -> Mesh:
	return once("box", func() -> ArrayMesh: return _drawn(15, func(m: MeshKit) -> void:
		m.stuff = "wood"
		m.box(Vector3(0, 0.030, 0), Vector3(0.170, 0.060, 0.120), HomeKit.WOOD, Vector3.ZERO, 0.004)
		m.box(Vector3(0, 0.066, 0), Vector3(0.180, 0.016, 0.130), HomeKit.PALE_WOOD, Vector3.ZERO, 0.004)
		m.stuff = "clay"
		for i in 6:
			m.ball(Vector3(0, 0.075, 0) + Vector3(corner(i).x, 0, corner(i).z) * 0.40, Vector3(0.015, 0.003, 0.015), [INKS["w"], INKS["g"], INKS["s"]][i % 3], 8, 4)
		_shell(m, Vector3(0, 0.080, 0), SHELLS[1], 1.3)
		m.stuff = ""))
