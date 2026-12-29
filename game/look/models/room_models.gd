class_name RoomModels
extends RefCounted
## The rooms inside the houses: a floor, and four walls drawn one by one so that those in the way can be left out. There
## are three ways to finish a room (Rooms.STYLES). A wall is drawn along x, about the middle of its foot, with its inside
## facing +z. What the window shows and the light it lets in are drawn for each time of day.

const TALL := 2.30
const SIDES := {"back": 0.0, "right": -PI * 0.5, "left": PI * 0.5, "front": PI}  ## How far each wall is turned from facing +z.
const SILL := 0.88
const WHITE := Color("fffaf0")
const HONEY := Color("d6a262")
const SPILL := {"dawn": Color("ffd2b4"), "day": Color("fff0c4"), "dusk": Color("ffb478"), "night": Color("6f86bd")}
## Behind the room there is only a colour, which goes with the hour.
const BEHIND := {"dawn": Color("c9a096"), "day": Color("7fa8a4"), "dusk": Color("84647f"), "night": Color("1c2442")}

const GABLE := {"boards": ["", "fffaf0"], "shells": ["", "5fa39a"], "cabin": ["", "a8693f"]}  ## What the wall is made of where it goes on up under the roof.

static var _made := {}


static func _keep(key: String, draw: Callable) -> ArrayMesh:
	if not _made.has(key):
		var m := MeshKit.new(absi(hash(key)) % 1000)
		draw.call(m)
		_made[key] = m.mesh()
	return _made[key]


## Which wall has a window, and how wide and high it is.
static func window_of(side: String, long: float) -> Vector2:
	match side:
		"back": return Vector2(1.15 if long < 5.0 else 1.7, 0.86)
		"left", "front": return Vector2(0.80, 0.70)
	return Vector2.ZERO


static func window_at(side: String, long: float) -> Vector3:
	var size := window_of(side, long)
	return Vector3(-0.15 if side == "back" else 0.0, SILL + size.y * 0.5, 0.0)


# --- The floor --------------------------------------------------------------------------------------------------------


## The floor in one look, and the stone and the sill round it in that of the walls.
## `hole` is the middle of the square that is left out for stairs from below.
static func ground(size: Vector2, style: String, below: String, hole := Vector2.INF) -> ArrayMesh:
	return _keep("ground %s %s %s %s" % [size, style, below, hole], func(m: MeshKit) -> void:
		var wood: Color = {"boards": HONEY, "shells": Color("e6dcc6"), "cabin": Color("b87a48")}[below]
		var foot: Color = {"boards": Color("b8b2a6"), "shells": Color("d9c3a2"), "cabin": Color("5b4238")}[style]
		if hole == Vector2.INF:
			m.box(Vector3(0, -0.21, 0), Vector3(size.x + 0.34, 0.34, size.y + 0.34), foot, Vector3.ZERO, 0.01)
			m.box(Vector3(0, -0.045, 0), Vector3(size.x + 0.24, 0.05, size.y + 0.24), wood.darkened(0.34), Vector3.ZERO, 0.004)
		else:
			for r: Rect2 in _round_a_hole(size + Vector2(0.34, 0.34), hole):
				m.box(Vector3(r.get_center().x, -0.21, r.get_center().y), Vector3(r.size.x, 0.34, r.size.y), foot, Vector3.ZERO, 0.0)
				m.box(Vector3(r.get_center().x, -0.045, r.get_center().y), Vector3(r.size.x - 0.05, 0.05, r.size.y - 0.05), wood.darkened(0.34), Vector3.ZERO, 0.0)
		m.glow = -1.75  # Scrubbed, so that the sky doesn't shine in it.
		var count := int(size.y * 4.0)
		for i in count:
			var z := -size.y * 0.5 + (i + 0.5) * 0.25
			var cut: float = size.x * [0.32, 0.66, 0.5, 0.78][i % 4]
			var parts := [[0.0, cut], [cut, size.x]]
			if absf(z - hole.y) < 0.5:
				var from := hole.x - 0.5 + size.x * 0.5
				parts = [[0.0, minf(cut, from)], [minf(cut, from), from], [from + 1.0, maxf(cut, from + 1.0)], [maxf(cut, from + 1.0), size.x]].filter(func(p: Array) -> bool: return p[1] - p[0] > 0.03)
			for part: Array in parts:
				m.box(Vector3(-size.x * 0.5 + (part[0] + part[1]) * 0.5, -0.02, z), Vector3(part[1] - part[0] - 0.014, 0.04, 0.236), m.vary(wood, 0.035), Vector3.ZERO, 0.002)
		m.glow = 0.0)


## A low sill all round, so that the room still has an edge where a wall is left out.
static func sill(size: Vector2, style: String) -> ArrayMesh:
	return _keep("sill %s %s" % [size, style], func(m: MeshKit) -> void:
		var rail := _trim(style)
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(0, 0.02, s * (size.y * 0.5 + 0.075)), Vector3(size.x + 0.28, 0.13, 0.12), rail, Vector3.ZERO, 0.004)
			m.box(Vector3(s * (size.x * 0.5 + 0.075), 0.02, 0), Vector3(0.12, 0.13, size.y + 0.06), rail, Vector3.ZERO, 0.004))


## The floor in four pieces about one square of it.
static func _round_a_hole(size: Vector2, hole: Vector2) -> Array[Rect2]:
	var all := Rect2(-size * 0.5, size)
	var h := Rect2(hole - Vector2(0.5, 0.5), Vector2.ONE)
	var out: Array[Rect2] = []
	for r: Rect2 in [Rect2(all.position, Vector2(size.x, h.position.y - all.position.y)), Rect2(all.position.x, h.end.y, size.x, all.end.y - h.end.y),
			Rect2(all.position.x, h.position.y, h.position.x - all.position.x, 1.0), Rect2(h.end.x, h.position.y, all.end.x - h.end.x, 1.0)]:
		if r.size.x > 0.01 and r.size.y > 0.01:
			out.append(r)
	return out


## Where the stairs come up: the last steps of them in the dark of the room below, and a rail about the back.
static func stairhead() -> ArrayMesh:
	return _keep("stairhead", func(m: MeshKit) -> void:
		var dark := Color("5b4238")
		m.box(Vector3(0, -0.36, 0), Vector3(1.0, 0.04, 1.0), dark.darkened(0.45), Vector3.ZERO, 0.0)
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(s * 0.485, -0.18, 0), Vector3(0.03, 0.36, 1.0), dark.darkened(0.15), Vector3.ZERO, 0.0)
			m.box(Vector3(0, -0.18, s * 0.485), Vector3(1.0, 0.36, 0.03), dark.darkened(0.15), Vector3.ZERO, 0.0)
		m.tube([Vector3(0, -0.34, 0), Vector3(0, 0.75, 0)], [0.05, 0.045], Color("7f5a42"), 8, 1)
		m.ball(Vector3(0, 0.8, 0), 0.075, HomeKit.BRASS, 8, 6)
		for i in 7:
			var a := 0.6 + (i + 4.5) / 11.0 * TAU
			m.box(Vector3(cos(a) * 0.24, -0.03 - (6 - i) * 0.052, sin(a) * 0.24), Vector3(0.40, 0.05, 0.23), m.vary(Color("d9b483"), 0.05), Vector3(0, -a, 0), 0.003)
		for p: Array in [[Vector3(-0.46, 0, -0.46), Vector3(0.46, 0, -0.46)], [Vector3(-0.46, 0, -0.46), Vector3(-0.46, 0, 0.46)]]:
			m.tube([p[0] + Vector3(0, 0.62, 0), p[1] + Vector3(0, 0.62, 0)], [0.028, 0.028], WHITE, 6, 1)
			for k: float in [0.0, 0.5, 1.0]:
				var at: Vector3 = p[0].lerp(p[1], k)
				m.tube([at, at + Vector3(0, 0.62, 0)], [0.022, 0.022], WHITE, 6, 1))


## What goes round the floor upstairs until there are walls: posts with a rope between them.
static func rail(long: float) -> ArrayMesh:
	return _keep("rail %s" % long, func(m: MeshKit) -> void:
		var n := maxi(2, roundi(long / 1.2))
		var step := long / n
		for i in n + 1:
			var x := -long * 0.5 + i * step
			m.tube([Vector3(x, 0, -0.03), Vector3(x, 0.78, -0.03)], [0.050, 0.042], m.vary(Color("a98a66"), 0.04), 7, 1)
			m.ball(Vector3(x, 0.80, -0.03), 0.055, Color("d9694a"), 8, 6)
			if i < n:
				for y: float in [0.40, 0.70]:
					m.tube([Vector3(x, y, -0.03), Vector3(x + step * 0.5, y - 0.06, -0.03), Vector3(x + step, y, -0.03)], [0.017, 0.017, 0.017], Color("e2cfa4"), 5, 6))


static func _trim(style: String) -> Color:
	return {"boards": Color("5f93a0"), "shells": Color("e08a6c"), "cabin": Color("6b4432")}[style]


## What runs along the walls: [from, to, colour].
static func bands(style: String) -> Array:
	return {"boards": [[0.0, 0.22, _trim("boards")], [1.95, 2.01, _trim("boards")], [TALL - 0.02, TALL + 0.07, HONEY]], "shells": [[0.0, 0.12, _trim("shells")], [TALL - 0.02, TALL + 0.07, Color("f1e2c4")]], "cabin": [[0.0, 0.16, _trim("cabin")]]}[style]


static func wood_of(below: String) -> Color:
	return {"boards": HONEY, "shells": Color("e6dcc6"), "cabin": Color("b87a48")}[below]


## The mat inside the door. It shows where the door is when its wall is left out.
static func mat() -> ArrayMesh:
	return _keep("mat", func(m: MeshKit) -> void:
		m.glow = -1.75
		for i in 9:
			var z := -0.34 + i * 0.085
			m.tube([Vector3(-0.21, 0.014, z), Vector3(0, 0.016, z + 0.006), Vector3(0.21, 0.014, z)], [0.034, 0.036, 0.034], Color("c9714f") if i in [1, 7] else m.vary(Color("cdb27c"), 0.03), 6, 4))


## The patch of light under the window at the back, as paler boards. It leans with the hour.
static func spill(size: Vector2, style: String, light: String) -> ArrayMesh:
	return _keep("spill %s %s %s" % [size, style, light], func(m: MeshKit) -> void:
		var wood: Color = {"boards": HONEY, "shells": Color("e6dcc6"), "cabin": Color("b87a48")}[style]
		var wide := window_of("back", size.x).x
		var lean: float = {"dawn": 0.55, "day": 0.12, "dusk": -0.50, "night": 0.30}[light]
		var bright: float = {"dawn": 0.55, "day": 0.62, "dusk": 0.60, "night": 0.20}[light]
		m.glow = -1.75
		for i in 7:
			var from := 0.62 + i * 0.25
			for half: float in [-1.0, 1.0]:
				if i == 3:
					continue  # The bar across the window.
				var x0 := -0.15 + lean * from + (0.03 if half > 0.0 else -wide * 0.5)
				var x1 := x0 + wide * 0.5 - 0.03
				var z := -size.y * 0.5 + from
				m.quad(Vector3(x0, 0.006, z - 0.115), Vector3(x1, 0.006, z - 0.115), Vector3(x1 + lean * 0.23, 0.006, z + 0.115), Vector3(x0 + lean * 0.23, 0.006, z + 0.115),
						m.vary(wood.lerp(SPILL[light], bright), 0.012), Vector3(0, -1, 0)))


# --- The walls --------------------------------------------------------------------------------------------------------


static func wall(side: String, long: float, door: float, style: String) -> ArrayMesh:
	return _keep("wall %s %s %s %s" % [side, long, door, style], func(m: MeshKit) -> void:
		var hole := window_of(side, long)
		var at := window_at(side, long)
		var holes: Array[Rect2] = []
		if hole != Vector2.ZERO:
			holes.append(Rect2(at.x - hole.x * 0.5, at.y - hole.y * 0.5, hole.x, hole.y))
		m.glow = -2.6  # Clear and even: a wall is behind everything else, and one of them is always in the shade.
		match style:
			"boards": _boards(m, long, holes)
			"shells": _shells(m, long, holes)
			"cabin": _cabin(m, long, holes)
		for s: float in [-1.0, 1.0]:  # Closes the corner.
			m.box(Vector3(s * (long * 0.5 + 0.02), TALL * 0.5, -0.045), Vector3(0.09, TALL, 0.10), {"boards": WHITE, "shells": Color("f1e2c4"), "cabin": Color("6b4432")}[style], Vector3.ZERO, 0.002)
		if hole != Vector2.ZERO:
			_frame(m, at, hole, style)
			Curtains.rail(m, at, hole, style)
		m.glow = 0.0
		if side in ["right", "left"] and is_finite(door):
			_door(m, Vector3(door, 0, 0), style))


## A piece of wall and floor in one look, for its picture.
static func sample(style: String) -> ArrayMesh:
	if style.begins_with("floor_"):
		return _floor_sample(style.trim_prefix("floor_"))
	if style == "stairs":
		return HouseView.sample("stairs")
	return _keep("sample " + style, func(m: MeshKit) -> void:
		var wood: Color = {"boards": HONEY, "shells": Color("e6dcc6"), "cabin": Color("b87a48")}[style]
		m.glow = -2.0
		match style:
			"boards": _boards(m, 2.0, [] as Array[Rect2])
			"shells": _shells(m, 2.0, [] as Array[Rect2])
			"cabin": _cabin(m, 2.0, [] as Array[Rect2])
		for i in 4:
			m.box(Vector3(0, -0.03, 0.13 + i * 0.25), Vector3(2.0, 0.06, 0.236), m.vary(wood, 0.035), Vector3.ZERO, 0.002))


static func _floor_sample(below: String) -> ArrayMesh:
	return _keep("floor " + below, func(m: MeshKit) -> void:
		var wood: Color = {"boards": HONEY, "shells": Color("e6dcc6"), "cabin": Color("b87a48")}[below]
		m.glow = -2.0
		for i in 8:
			for half: Array in [[-1.0, -0.35 + 0.35 * (i % 3)], [-0.35 + 0.35 * (i % 3), 1.0]]:
				m.box(Vector3((half[0] + half[1]) * 0.5, 0.0, -0.75 + i * 0.25), Vector3(half[1] - half[0] - 0.014, 0.08, 0.236), m.vary(wood, 0.045), Vector3.ZERO, 0.002))


## Boards standing or lying side by side, cut round the holes. `upright` ones go up.
static func _cover(m: MeshKit, long: float, holes: Array[Rect2], wide: float, upright: bool, color: Callable) -> void:
	var run := long if upright else TALL
	var count := roundi(run / wide)
	wide = run / count
	for i in count:
		var from := i * wide - (long * 0.5 if upright else 0.0)
		var pieces := [[0.0, TALL] if upright else [-long * 0.5, long * 0.5]]
		for hole in holes:
			var low := hole.position.x if upright else hole.position.y
			var high := hole.end.x if upright else hole.end.y
			if from + wide * 0.5 < low or from + wide * 0.5 > high:
				continue
			pieces = [[pieces[0][0], hole.position.y if upright else hole.position.x], [hole.end.y if upright else hole.end.x, pieces[0][1]]]
		for p: Array in pieces:
			var mid: float = (p[0] + p[1]) * 0.5
			var tall: float = p[1] - p[0]
			if upright:
				m.box(Vector3(from + wide * 0.5, mid, -0.05), Vector3(wide * 0.95, tall, 0.09), color.call(i), Vector3.ZERO, 0.003)
			else:
				m.box(Vector3(mid, from + wide * 0.5, -0.05), Vector3(tall, wide * 0.95, 0.09), color.call(i), Vector3.ZERO, 0.003)


## Whitewashed boards, a blue skirting and a blue line along the top.
static func _boards(m: MeshKit, long: float, holes: Array[Rect2]) -> void:
	var trim := _trim("boards")
	_cover(m, long, holes, 0.25, true, func(_i: int) -> Color: return m.vary(WHITE, 0.022))
	m.box(Vector3(0, 0.11, 0.012), Vector3(long, 0.22, 0.05), trim, Vector3.ZERO, 0.003)
	m.box(Vector3(0, TALL + 0.03, -0.05), Vector3(long + 0.24, 0.10, 0.18), HONEY, Vector3.ZERO, 0.005)
	m.box(Vector3(0, 1.98, 0.010), Vector3(long, 0.07, 0.035), trim, Vector3.ZERO, 0.003)


## Sea-green plaster with a band of scallops pressed into it at the foot and a row of them along the top.
static func _shells(m: MeshKit, long: float, holes: Array[Rect2]) -> void:
	var plaster := Color("5fa39a")
	_cover(m, long, holes, long / 16.0, true, func(_i: int) -> Color: return m.vary(plaster, 0.010))
	m.box(Vector3(0, 0.06, 0.014), Vector3(long, 0.12, 0.06), _trim("shells"), Vector3.ZERO, 0.003)
	m.box(Vector3(0, TALL + 0.03, -0.05), Vector3(long + 0.24, 0.10, 0.18), Color("f1e2c4"), Vector3.ZERO, 0.005)
	var tones := [Color("f7ead2"), Color("f0b39a"), Color("f7ead2"), Color("eec778")]
	var step := long / roundf(long / 0.33)
	var n := int(roundf(long / step))
	for row in 2:
		for i in n - row:
			_scallop(m, Vector3(-long * 0.5 + step * (i + 0.5 + row * 0.5), 0.20 + row * 0.25, 0.0), step * 0.50, m.vary(tones[(i + row) % 4], 0.02))
	for i in n:
		_scallop(m, Vector3(-long * 0.5 + step * (i + 0.5), TALL - 0.30, 0.0), step * 0.48, m.vary(tones[(i + 1) % 4], 0.02))
	for i in n + 1:  # A string of small round ones under the top row.
		m.ball(Vector3(-long * 0.5 + step * i, TALL - 0.36, 0.0), Vector3(0.045, 0.045, 0.030), Color("f9f0de"), 8, 5)


## A scallop lying against the wall with its hinge down.
static func _scallop(m: MeshKit, at: Vector3, wide: float, color: Color) -> void:
	m.surf(18, 4, func(u: float, v: float) -> Vector3:
		var a := lerpf(-0.18, PI + 0.18, u)
		var rib := 0.5 + 0.5 * cos(u * TAU * 6.0)
		var r := wide * v * (0.95 + 0.05 * rib)
		return at + Vector3(cos(a) * r, 0.05 * wide + sin(a) * r * 1.05, 0.075 * sin(minf(v * 1.15, 1.0) * PI) * (0.72 + 0.28 * rib) + 0.002),
		func(u: float, v: float, _p: Vector3) -> Color:
			return color.darkened(0.20 * (0.5 - 0.5 * cos(u * TAU * 6.0))).lerp(Color("fff8ea"), 0.35 * (1.0 - v)), false, true)


## Varnished planks from stem to stern, with the ship's ribs standing out of them.
static func _cabin(m: MeshKit, long: float, holes: Array[Rect2]) -> void:
	var wood := Color("a8693f")
	var rib := Color("6b4432")
	_cover(m, long, holes, 0.23, false, func(_i: int) -> Color: return m.vary(wood, 0.03))
	m.box(Vector3(0, 0.09, 0.012), Vector3(long, 0.18, 0.06), rib, Vector3.ZERO, 0.003)
	m.box(Vector3(0, TALL + 0.03, -0.04), Vector3(long + 0.24, 0.12, 0.22), rib, Vector3.ZERO, 0.005)
	for x: float in [-long * 0.5 + 0.09, long * 0.5 - 0.09]:
		m.tube([Vector3(x, 0.0, 0.03), Vector3(x, 1.3, 0.03), Vector3(x, 1.9, 0.07), Vector3(x, TALL, 0.20)], [0.075, 0.075, 0.08, 0.09], rib, 8, 10)
	m.box(Vector3(0, 0.62, 0.012), Vector3(long, 0.05, 0.03), HomeKit.BRASS, Vector3.ZERO, 0.002)


static func _frame(m: MeshKit, at: Vector3, size: Vector2, style: String) -> void:
	var c: Color = {"boards": HONEY, "shells": Color("f7ead2"), "cabin": HomeKit.BRASS}[style]
	if style == "cabin":
		_porthole_frame(m, at, size, c)
		return
	for s: float in [-1.0, 1.0]:
		m.box(at + Vector3(0, s * (size.y * 0.5 + 0.03), 0.0), Vector3(size.x + 0.20, 0.10, 0.16), c, Vector3.ZERO, 0.004)
		m.box(at + Vector3(s * (size.x * 0.5 + 0.03), 0, 0.0), Vector3(0.10, size.y, 0.16), c, Vector3.ZERO, 0.004)
	m.box(at + Vector3(0, 0, -0.02), Vector3(0.045, size.y, 0.05), c, Vector3.ZERO, 0.002)
	m.box(at + Vector3(0, 0, -0.02), Vector3(size.x, 0.045, 0.05), c, Vector3.ZERO, 0.002)
	m.box(at + Vector3(0, -size.y * 0.5 - 0.06, 0.10), Vector3(size.x + 0.32, 0.055, 0.20), c, Vector3.ZERO, 0.004)


## Round brass ones side by side in place of one wide window, with planks filling the corners.
static func _porthole_frame(m: MeshKit, at: Vector3, size: Vector2, brass: Color) -> void:
	var n := maxi(1, int(size.x / 0.78))
	var cell := size.x / n
	var r := minf(cell, size.y) * 0.5 - 0.06
	for i in n:
		var c := at + Vector3((i - (n - 1) * 0.5) * cell, 0, 0)
		m.surf(48, 1, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var far := minf((cell * 0.5 + (0.06 if n == 1 else 0.0)) / maxf(absf(cos(a)), 0.001), (size.y * 0.5 + 0.13) / maxf(absf(sin(a)), 0.001))
			var out := lerpf(r, far, 1.0 - v)
			return c + Vector3(cos(a) * out, sin(a) * out, 0.004), Color("a8693f"), true, false)
		m.tube(range(25).map(func(k: int) -> Vector3: return c + Vector3(cos(k * TAU / 24.0) * r, sin(k * TAU / 24.0) * r, 0.01)), range(25).map(func(_k: int) -> float: return 0.055), brass, 8, 24)
		for k in 6:
			var a := k * TAU / 6.0 + 0.3
			m.ball(c + Vector3(cos(a) * (r + 0.005), sin(a) * (r + 0.005), 0.062), 0.017, brass.lightened(0.25), 6, 4)


static func _door(m: MeshKit, at: Vector3, style: String) -> void:
	var c: Color = {"boards": Color("d9694a"), "shells": Color("f1e2c4"), "cabin": Color("3f7f86")}[style]
	var post: Color = {"boards": HONEY, "shells": Color("e08a6c"), "cabin": Color("6b4432")}[style]
	for s: float in [-1.0, 1.0]:
		m.box(at + Vector3(s * 0.47, 0.90, 0.03), Vector3(0.11, 1.80, 0.12), post, Vector3.ZERO, 0.004)
	m.box(at + Vector3(0, 1.84, 0.03), Vector3(1.12, 0.12, 0.14), post, Vector3.ZERO, 0.004)
	for i in 5:
		m.box(at + Vector3(-0.33 + i * 0.165, 0.90, 0.028), Vector3(0.158, 1.76, 0.05), m.vary(c, 0.02), Vector3.ZERO, 0.003)
	for y: float in [0.38, 1.42]:
		m.box(at + Vector3(0, y, 0.062), Vector3(0.80, 0.11, 0.03), c.darkened(0.16), Vector3.ZERO, 0.003)
	m.ball(at + Vector3(-0.31, 0.90, 0.10), 0.045, HomeKit.BRASS, 10, 7)
	if style == "cabin":
		m.tube(range(17).map(func(k: int) -> Vector3: return at + Vector3(cos(k * TAU / 16.0) * 0.15, 1.12 + sin(k * TAU / 16.0) * 0.15 + 0.0, 0.066)), range(17).map(func(_k: int) -> float: return 0.028), HomeKit.BRASS, 6, 16)
	elif style == "shells":
		_scallop(m, at + Vector3(0, 0.95, 0.055), 0.20, Color("f0b39a"))


# --- What the window shows ----------------------------------------------------------------------------------------------


## Sky and sea at this time of day, plain and without glaze, so that it looks far away.
static func pane(side: String, long: float, light: String, grey := false) -> ArrayMesh:
	return _keep("pane %s %s %s %s" % [side, long, light, grey], func(m: MeshKit) -> void:
		var size := window_of(side, long)
		var at := window_at(side, long) + Vector3(0, 0, -0.07)
		var tones: Array = {"dawn": ["b7bfe0", "ffc9a6", "7f93bd"], "day": ["8fcbe6", "e2f3ee", "3f86b0"], "dusk": ["8a6fae", "ff9d62", "5a5590"], "night": ["27397c", "5570b4", "1f2f6b"]}[light]
		if grey:
			tones = {"dawn": ["8d91a3", "c4b8b4", "66758c"], "day": ["8a9ea8", "bccaca", "4f7480"], "dusk": ["6b6480", "a98a86", "4a4c6b"], "night": ["1f2947", "34436b", "18223f"]}[light]
		m.glow = -3.0
		var sea := 0.36
		m.surf(1, 6, func(u: float, v: float) -> Vector3:
			return at + Vector3((u - 0.5) * size.x, (lerpf(sea, 1.0, v) - 0.5) * size.y, 0), func(_u: float, v: float, _p: Vector3) -> Color: return Color(tones[1]).lerp(Color(tones[0]), v))
		m.surf(1, 2, func(u: float, v: float) -> Vector3:
			return at + Vector3((u - 0.5) * size.x, (lerpf(0.0, sea, v) - 0.5) * size.y, 0), func(_u: float, v: float, _p: Vector3) -> Color: return Color(tones[2]).lerp(Color(tones[1]), 0.30 * v))
		var disc: Array = {"dawn": [-0.26, 0.47, 0.09, "fff0d0"], "day": [0.24, 0.80, 0.07, "fffbe8"], "dusk": [0.24, 0.44, 0.11, "ffe2a0"], "night": [0.25, 0.76, 0.09, "f6f0d6"]}[light]
		m.glow = 0.6 if light == "dusk" else -3.0
		if grey:  # Cloud from one side to the other, and nothing shines through it.
			m.glow = -3.0
			for c: Array in [[-0.30, 0.92, 0.26], [0.02, 0.86, 0.30], [0.34, 0.93, 0.22], [-0.16, 0.74, 0.20], [0.27, 0.70, 0.17]]:
				var wide: float = minf(c[2], 0.5 - absf(c[0])) * size.x
				m.ball(at + Vector3(c[0] * size.x, (minf(c[1], 0.90) - 0.5) * size.y, 0.002), Vector3(wide, 0.085, 0.003), Color(tones[0]).darkened(0.14 * (c[1] - 0.6)).lerp(Color(tones[1]), 0.25), 14, 4)
			m.glow = 0.0
			return
		m.ball(at + Vector3(disc[0] * size.x, (disc[1] - 0.5) * size.y, 0.004), Vector3(disc[2], disc[2], 0.004), Color(disc[3]), 16, 4)
		m.glow = -3.0
		if light == "night":
			for i in 9:
				m.ball(at + Vector3(m.rng.randf_range(-0.46, 0.46) * size.x, m.rng.randf_range(-0.02, 0.46) * size.y, 0.004), Vector3(0.010, 0.010, 0.003), Color("fff6d8"), 5, 3)
		else:
			for c: Array in [[-0.20, 0.72, 0.17], [-0.10, 0.75, 0.12], [0.06, 0.60, 0.13]]:
				m.ball(at + Vector3(c[0] * size.x, (c[1] - 0.5) * size.y, 0.002), Vector3(c[2], c[2] * 0.36, 0.003), Color(tones[1]).lerp(Color.WHITE, 0.65), 12, 4)
		m.glow = 0.0)
