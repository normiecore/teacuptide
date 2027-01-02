class_name SharedModels
extends RefCounted
## What friends build together, the little copies they take home, and the parcels they leave. Drawn like ObjectModels.

const HEIGHT := {"sandcastle": 1.05, "driftwood_arch": 2.2, "lantern_string": 2.1, "feast_table": 0.55, "parcel": 0.4, "guest_book": 0.95, "half_shell": 0.5, "deep_bell": 0.95, "humming_shell": 0.42, "tin_bath": 0.40, "big_teapot": 0.80, "ferry_bucket": 1.1, "first_cup": 0.70, "door_lamp": 1.35, "door_lamp_off": 1.35, "mending_tray": 0.95,
	"small_sandcastle": 0.5, "small_driftwood_arch": 0.75, "small_lantern_string": 0.75, "small_feast_table": 0.3,
	"patchwork": SewingModels.HEIGHT.patchwork, "patchwork_cushion": SewingModels.HEIGHT.patchwork_cushion}
const WOOD := Color("a98a66")
const WATER := {"tin_bath": 0.298, "ferry_bucket": BucketModels.WATER}  ## How high the water in it is.
const PALE := Color("c9b699")
const DARK_WOOD := Color("7f624c")
const ROPE := Color("e2cfa4")
const BOOK_GLAZE := Color("2f7f86")
const PALE_PAGE := Color("f7ead0")
const SAND := Color("e4c891")
const WET := Color("c9a56d")
const PAPER := [Color("f4d58a"), Color("ef9a78"), Color("f3e6c4"), Color("9fc7b4"), Color("f0b8b0"), Color("f4d58a")]
## A cushion on each side for every two tiles or so. The table is low, and legs go under it.
const SEATS := {"feast_table": [Vector3(0, -0.13, 0.76), PI, "floor"]}
const CUSHIONS := [-0.93, 0.0, 0.93]


static func has(id: String) -> bool:
	return HEIGHT.has(id)


static func lamp_point(id: String) -> Vector3:
	return {"lantern_string": Vector3(0, 1.75, 0), "small_lantern_string": Vector3(0, 0.5, 0), "half_shell": Vector3(0, 0.27, 0.12), "mending_tray": MendingModels.LAMP, "door_lamp": Vector3(0.16, 0.75, 0.0)}.get(id, Vector3.INF)


static func _mending_tray(m: MeshKit) -> void:
	MendingModels.tray(m)


## The bell from the quiet chamber, hung in a low frame so that it can ring.
static func _deep_bell(m: MeshKit) -> void:
	for side: float in [-0.42, 0.42]:
		m.stick(Vector3(side, 0, 0.20), Vector3(side * 0.93, 0.92, 0.0), 0.036, DARK_WOOD)
		m.stick(Vector3(side, 0, -0.20), Vector3(side * 0.93, 0.92, 0.0), 0.036, DARK_WOOD)
	m.stick(Vector3(-0.48, 0.90, 0), Vector3(0.48, 0.90, 0), 0.042, WOOD)
	m.xf = Transform3D(Basis.IDENTITY, Vector3(0, 0.17, 0))
	ChamberModels.bell(m, 0.70)
	m.xf = Transform3D()
	m.tube([Vector3(-0.05, 0.94, 0), Vector3(0, 0.955, 0.05), Vector3(0.05, 0.94, 0), Vector3(0, 0.82, 0)], [0.016, 0.016, 0.016, 0.016], ROPE, 5, 10)


## A small one of the tall shell on Long Sand, in a saucer of sand so that it stands up.
static func _humming_shell(m: MeshKit) -> void:
	m.stuff = "stone"
	m.ball(Vector3(0, 0.02, 0), Vector3(0.19, 0.035, 0.17), SAND, 14, 5)
	m.xf = Transform3D(Basis(Vector3.UP, 0.35).scaled(Vector3.ONE * 0.21), Vector3(0.02, 0.02, 0))
	ListeningModels._shell(m, 14, 46)
	m.xf = Transform3D()
	m.stuff = ""


## The tin bath from behind the Green Pool, with whatever rain there has been in it.
static func _tin_bath(m: MeshKit) -> void:
	BathModels.tin(m, 0.84)
	m.xf = Transform3D(Basis.IDENTITY, Vector3(0, WATER.tin_bath, 0))
	BathModels.tin_water(m, 0.84)
	m.xf = Transform3D()


## The big teapot out of the buried hut, with its lid beside it.
static func _big_teapot(m: MeshKit) -> void:
	HutModels.big_pot(m)


## The bucket from the ferry boathouse. The crab was carried about in it once.
static func _ferry_bucket(m: MeshKit) -> void:
	BoathouseModels.bucket(m, BucketModels.HIGH)
	m.xf = Transform3D(Basis.IDENTITY, Vector3(0, WATER.ferry_bucket, 0))
	BucketModels.water(m)
	m.xf = Transform3D()


## The teacup, on the lid of the box it was kept in.
static func _first_cup(m: MeshKit) -> void:
	CupboardModels.at_home(m)


## One of the two halves of a cockle, standing on its hinge with its inside to the front. Somewhere there is another that
## fits it. A lit one has a light behind the pearl.
static func _half_shell(m: MeshKit) -> void:
	_half(m, 0.5)


## The lamp from the old shell on Grass Shoulder, on a hook of its own beside the way in.
static func _door_lamp(m: MeshKit, lit := true) -> void:
	m.stuff = "stone"
	m.ball(Vector3(-0.13, 0.03, 0), Vector3(0.20, 0.09, 0.19), Color("cdbfa6"), 12, 5)
	m.stuff = "wood"
	m.tube([Vector3(-0.13, 0.0, 0), Vector3(-0.15, 0.55, 0.01), Vector3(-0.12, 1.02, 0), Vector3(-0.02, 1.26, 0), Vector3(0.12, 1.28, 0), Vector3(0.20, 1.19, 0)], [0.052, 0.044, 0.040, 0.036, 0.030, 0.022], Color("a97a4a"), 9, 18)
	m.stuff = ""
	var was := m.xf
	m.xf = was * Transform3D(Basis.IDENTITY, Vector3(0.17, 1.24, 0))
	OldHouseModels.lamp(m, lit)
	m.xf = was


static func _door_lamp_off(m: MeshKit) -> void:
	_door_lamp(m, false)


static func _half_shell_off(m: MeshKit) -> void:
	_half(m, 0.0)


static func _half(m: MeshKit, glow: float) -> void:
	m.part(1, "set")
	m.ball(Vector3(0, 0.03, -0.02), Vector3(0.24, 0.05, 0.15), Color("a3988a"), 14, 5, 0.06)
	m.part(2, "shape")
	m.xf = Transform3D(Basis(Vector3.RIGHT, -0.20), Vector3(0, 0.05, 0.02))
	for inside: bool in [false, true]:
		m.glow = glow * 0.55 if inside else 0.0
		m.surf(44, 9, func(u: float, v: float) -> Vector3:
			# A fan from the hinge, with ribs that end in a frilled edge.
			var a := lerpf(-1.32, 1.32, u)
			var rib := cos(u * TAU * 11.0)
			var far := v * (0.415 - 0.07 * absf(a) + 0.012 * rib * v)
			var deep := 0.135 * sin(minf(v * 1.12, 1.0) * PI * 0.88) * cos(a * 0.62) + 0.008 * rib * v
			return Vector3(sin(a) * far, 0.02 + cos(a) * far, -deep + (0.022 if inside else 0.0)),
			func(u: float, v: float, _p: Vector3) -> Color:
				if inside:
					return Color("fdeedd").lerp(Color("f6b7a4"), smoothstep(0.35, 1.0, v)).lerp(Color("ffe0a0"), glow * (1.0 - v) * 0.7)
				return Color("e58a6c").lerp(Color("f6d3b4"), 0.5 + 0.5 * cos(u * TAU * 11.0)).darkened(0.12 * absf(sin(v * 14.0))), false, false)
	m.glow = 0.0
	m.ball(Vector3(0, 0.02, -0.03), Vector3(0.075, 0.045, 0.05), Color("d97e62"), 10, 6)
	if glow > 0.0:
		m.glow = 1.0
		m.ball(Vector3(0, 0.15, -0.035), 0.042, Color("ffe2a4"), 10, 7)
		m.glow = 0.0
	m.xf = Transform3D.IDENTITY


static func _parcel(m: MeshKit) -> void:
	m.part(1, "shape")
	m.box(Vector3(0, 0.15, 0), Vector3(0.44, 0.28, 0.36), Color("e8d9b6"), Vector3(0, 0.12, 0), 0.02)
	m.part(2, "rope")
	m.box(Vector3(0, 0.152, 0), Vector3(0.052, 0.292, 0.374), Color("d9694a"), Vector3(0, 0.12, 0), 0.0)
	m.box(Vector3(0, 0.152, 0), Vector3(0.454, 0.292, 0.052), Color("d9694a"), Vector3(0, 0.12, 0), 0.0)
	m.part(3, "hang")
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(0, 0.30, 0), Vector3(s * 0.10, 0.38, 0.02), Vector3(s * 0.13, 0.33, 0.03), Vector3(0, 0.30, 0.01)], [0.020, 0.024, 0.024, 0.020], Color("d9694a"), 6, 10)
	m.ball(Vector3(0, 0.31, 0), Vector3(0.035, 0.028, 0.035), Color("b9533a"), 7, 5)
	m.blade(Vector3(0.05, 0.30, 0.05), Vector3(0.13, 0.05, 0.09), 0.06, Color("5f9d4c"), Color("9cc46a"), 0.2, 0.0)


## A round tower with a crenellated top and one little window.
static func _tower(m: MeshKit, at: Vector3, wide: float, high: float) -> void:
	m.tube([at, at + Vector3(0, high, 0)], [wide * 1.12, wide], m.vary(SAND, 0.03), 14, 2)
	m.tube([at + Vector3(0, high - 0.01, 0), at + Vector3(0, high + 0.05, 0)], [wide * 1.16, wide * 1.16], SAND.lightened(0.10), 14, 1)
	for i in 6:
		var a := i * TAU / 6.0
		m.box(at + Vector3(cos(a) * wide * 0.92, high + 0.085, sin(a) * wide * 0.92), Vector3(0.07, 0.08, 0.07), SAND.lightened(0.06), Vector3(0, -a, 0), 0.008)


static func _sandcastle(m: MeshKit) -> void:
	m.part(0, "shape")
	m.ball(Vector3(0, 0.0, 0), Vector3(0.93, 0.10, 0.93), WET, 30, 6, 0.02)
	m.part(1, "shape")  # The moat, with the sea let in.
	var ring := range(25).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 24.0) * 0.74, 0.080, sin(i * TAU / 24.0) * 0.74))
	m.tube(ring, range(25).map(func(_i: int) -> float: return 0.055), Color("6fb2b8"), 7, 48)
	m.part(2, "shape")
	m.ball(Vector3(0, 0.06, 0), Vector3(0.62, 0.16, 0.62), SAND, 24, 6, 0.02)
	m.part(3, "shape")
	for p: Vector2 in [Vector2(-0.40, 0.40), Vector2(0.40, 0.40), Vector2(0.40, -0.40), Vector2(-0.40, -0.40)]:
		_tower(m, Vector3(p.x, 0.08, p.y), 0.13, 0.38)
	m.part(4, "shape")
	for w: Array in [[Vector3(0, 0.23, -0.40), Vector3(0.62, 0.24, 0.10)], [Vector3(-0.40, 0.23, 0), Vector3(0.10, 0.24, 0.62)], [Vector3(0.40, 0.23, 0), Vector3(0.10, 0.24, 0.62)],
			[Vector3(-0.21, 0.23, 0.40), Vector3(0.20, 0.24, 0.10)], [Vector3(0.21, 0.23, 0.40), Vector3(0.20, 0.24, 0.10)]]:
		m.box(w[0], w[1], m.vary(SAND, 0.02), Vector3.ZERO, 0.01)
	m.box(Vector3(0, 0.33, 0.40), Vector3(0.26, 0.07, 0.11), SAND.lightened(0.05), Vector3.ZERO, 0.008)
	m.part(5, "shape")
	_tower(m, Vector3(0, 0.10, -0.06), 0.20, 0.58)
	m.ball(Vector3(0, 0.52, 0.145), Vector3(0.045, 0.065, 0.02), Color("8f6f45"), 8, 6)
	m.part(6, "hang")
	for i in 9:  # Shells along the walls.
		var a := i * TAU / 9.0 + 0.3
		m.ball(Vector3(cos(a) * 0.585, 0.135, sin(a) * 0.585), Vector3(0.050, 0.032, 0.045), [Color("f0a08c"), Color("f7ead6"), Color("e9b44c")][i % 3], 8, 5)
	m.box(Vector3(0, 0.11, 0.68), Vector3(0.20, 0.025, 0.34), WOOD, Vector3.ZERO, 0.006)
	m.part(7, "light")
	m.stick(Vector3(0, 0.66, -0.06), Vector3(0, 1.04, -0.06), 0.012, DARK_WOOD, 5)
	m.surf(6, 3, func(u: float, v: float) -> Vector3:
		return Vector3(0.012 + 0.24 * u, 1.03 - 0.15 * lerpf(v, 0.5, u), -0.06 + 0.025 * sin(u * 6.0)), Color("d9694a"), false, false, func(u: float, _v: float) -> float: return 0.06 * u)


static func _driftwood_arch(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.part(1 if s < 0.0 else 2, "post")
		m.ball(Vector3(s * 1.18, 0.04, 0), Vector3(0.24, 0.10, 0.22), Color("b8b2a6"), 9, 6, 0.07)
		m.tube([Vector3(s * 1.20, 0, -0.10), Vector3(s * 1.26, 0.75, -0.06), Vector3(s * 1.12, 1.55, -0.04), Vector3(s * 0.78, 2.04, -0.02)], [0.085, 0.075, 0.070, 0.055], PALE, 8, 14)
		m.tube([Vector3(s * 1.15, 0, 0.12), Vector3(s * 1.08, 0.70, 0.10), Vector3(s * 1.20, 1.45, 0.06), Vector3(s * 0.92, 1.98, 0.05)], [0.060, 0.055, 0.050, 0.040], WOOD, 7, 14)
	m.part(3, "lay")
	m.tube([Vector3(-1.00, 1.90, -0.03), Vector3(-0.45, 2.17, 0), Vector3(0.40, 2.19, 0.02), Vector3(1.02, 1.88, 0)], [0.055, 0.070, 0.066, 0.050], PALE.lightened(0.05), 8, 14)
	m.part(4, "lay")
	m.tube([Vector3(-1.06, 1.74, 0.06), Vector3(-0.40, 2.08, 0.07), Vector3(0.45, 2.09, 0.05), Vector3(1.08, 1.72, 0.06)], [0.035, 0.045, 0.045, 0.035], DARK_WOOD, 7, 14)
	m.part(5, "rope")
	for x: float in [-0.93, -0.30, 0.34, 0.95]:
		for i in 3:
			m.tube(range(9).map(func(j: int) -> Vector3: return Vector3(x + (i - 1) * 0.045, 2.12 - 0.42 * maxf(0.0, absf(x) - 0.35) + 0.105 * sin(j * TAU / 8.0), 0.03 + 0.125 * cos(j * TAU / 8.0))), range(9).map(func(_j: int) -> float: return 0.013), ROPE, 5, 14)
	m.part(6, "drape")
	m.sway = 0.02
	for i in 22:
		var a := lerpf(0.35, PI - 0.35, i / 21.0)
		m.ball(Vector3(-cos(a) * 1.20, 0.80 + sin(a) * 1.46, 0.10 * sin(i * 2.4)), Vector3(0.12, 0.080, 0.11), m.vary(Color("6b9d58"), 0.05), 8, 5, 0.1)
		if i % 3 == 1:
			m.daisy(Vector3(-cos(a) * 1.20, 0.86 + sin(a) * 1.46, 0.20), 0.07, [Color("fbf3e2"), Color("f0a0b8")][i % 2], Color("f2c63d"), 7)
	m.part(7, "hang")
	for i in 3:  # Shells on threads, above anybody's hat.
		var x := -0.62 + i * 0.62
		m.stick(Vector3(x, 2.05, 0.02), Vector3(x, 1.88, 0.02), 0.006, ROPE, 4)
		m.ball(Vector3(x, 1.85, 0.02), Vector3(0.055, 0.045, 0.035), [Color("f0a08c"), Color("f7ead6"), Color("9fc7b4")][i], 8, 6)
	m.sway = 0.0


static func _lantern_string_off(m: MeshKit) -> void:
	_lantern_string(m, false)


static func _on_string(t: float) -> Vector3:
	return Vector3(lerpf(-1.36, 1.36, t), 2.10 - 0.40 * t * (1.0 - t), 0)


static func _lantern_string(m: MeshKit, lit := true) -> void:
	for s: float in [-1.0, 1.0]:
		m.part(1 if s < 0.0 else 2, "post")
		m.ball(Vector3(s * 1.36, 0.04, 0), Vector3(0.12, 0.09, 0.18), Color("b8b2a6"), 9, 6, 0.06)
		m.tube([Vector3(s * 1.36, 0, 0), Vector3(s * 1.38, 1.1, 0), Vector3(s * 1.36, 2.14, 0)], [0.055, 0.050, 0.040], PALE, 7, 8)
	m.part(3, "rope")
	m.tube(range(9).map(func(i: int) -> Vector3: return _on_string(i / 8.0)), range(9).map(func(_i: int) -> float: return 0.012), ROPE, 5, 20)
	for i in 6:
		m.part(4 + i / 2, "hang")
		var at := _on_string(0.11 + 0.156 * i)
		m.stick(at, at - Vector3(0, 0.05, 0), 0.008, DARK_WOOD, 4)
		m.tube([at - Vector3(0, 0.045, 0), at - Vector3(0, 0.065, 0)], [0.045, 0.050], DARK_WOOD, 8, 1)
		m.glow = 1.0 if lit else 0.0
		m.ball(at - Vector3(0, 0.145, 0), Vector3(0.098, 0.092, 0.098), PAPER[i] if lit else PAPER[i].darkened(0.18), 12, 8)
		m.glow = 0.0
		m.tube([at - Vector3(0, 0.225, 0), at - Vector3(0, 0.242, 0)], [0.045, 0.040], DARK_WOOD, 8, 1)


static func _feast_table(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.part(1, "post")
		for z: float in [-0.24, 0.24]:
			m.stick(Vector3(s * 1.32, 0, z), Vector3(s * 1.28, 0.42, z), 0.045, DARK_WOOD, 7)
	m.part(2, "lay")
	for i in 3:
		m.box(Vector3(0, 0.45, (i - 1) * 0.225), Vector3(2.84, 0.05, 0.215), m.vary(Color("c4a57c"), 0.03), Vector3.ZERO, 0.006)
	m.part(3, "drape")
	m.surf(24, 4, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 2.86, 0.481, (v - 0.5) * 0.30),
		func(u: float, _v: float, _p: Vector3) -> Color: return Color("4f8f98") if int(u * 23.99) % 4 < 2 else Color("f2e4c6"), false, false)
	m.part(4, "drape")
	for i in 6:
		var at := Vector3(CUSHIONS[i % 3], 0.045, 0.76 if i < 3 else -0.76)
		m.ball(at, Vector3(0.235, 0.050, 0.215), [Color("d9694a"), Color("e9b44c"), Color("6fa0a8")][(i + i / 3) % 3], 14, 6)
	m.part(5, "hang")
	for i in 6:  # A bowl at every place.
		var at := Vector3(CUSHIONS[i % 3], 0.475, 0.215 if i < 3 else -0.215)
		m.tube([at, at + Vector3(0, 0.055, 0)], [0.055, 0.098], Color("f4ead6") if i % 2 else Color("8fb9bd"), 12, 2)
		m.ball(at + Vector3(0, 0.045, 0), Vector3(0.082, 0.022, 0.082), [Color("e39a4a"), Color("8fae58"), Color("d9604f")][i % 3], 10, 4)
	m.part(6, "hang")
	m.ball(Vector3(-0.47, 0.50, 0), Vector3(0.20, 0.028, 0.115), DARK_WOOD, 12, 5)
	for i in 5:
		m.ball(Vector3(-0.59 + 0.06 * i, 0.555 + 0.02 * (i % 2), 0.03 * (i % 3 - 1)), 0.048, [Color("e8b93c"), Color("d9604f"), Color("9cc05a")][i % 3], 9, 6)
	m.box(Vector3(0.50, 0.51, 0), Vector3(0.30, 0.075, 0.13), Color("d2985a"), Vector3(0, 0.2, 0), 0.02)
	m.part(7, "light")
	for x: float in [-0.10, 0.10]:
		m.tube([Vector3(x, 0.48, 0), Vector3(x, 0.60, 0)], [0.028, 0.026], Color("f7efdf"), 8, 1)
		m.glow = 1.0
		m.ball(Vector3(x, 0.635, 0), Vector3(0.018, 0.034, 0.018), Color("ffd27a"), 7, 6)
		m.glow = 0.0


## Finished ones, for their pictures. In the garden each is drawn as it was sewn: see Home._make_thing.
static func _patchwork(m: MeshKit) -> void:
	SewingModels.draw(m, "patchwork", SewingModels.SAMPLE)


static func _patchwork_cushion(m: MeshKit) -> void:
	SewingModels.draw(m, "patchwork_cushion", SewingModels.SAMPLE)


# --- The little ones ----------------------------------------------------------------------------------------------


static func _little(m: MeshKit, draw: Callable, size: float) -> void:
	m.part(1, "lay")
	m.box(Vector3(0, 0.03, 0), Vector3(0.92, 0.06, 0.52), DARK_WOOD, Vector3.ZERO, 0.01)
	m.xf = Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(0, 0.06, 0))
	draw.call(m)
	m.xf = Transform3D.IDENTITY


static func _small_sandcastle(m: MeshKit) -> void:
	_little(m, _sandcastle, 0.27)


static func _small_driftwood_arch(m: MeshKit) -> void:
	_little(m, _driftwood_arch, 0.30)


static func _small_lantern_string(m: MeshKit) -> void:
	_little(m, _lantern_string, 0.30)


static func _small_lantern_string_off(m: MeshKit) -> void:
	_little(m, _lantern_string_off, 0.30)


static func _small_feast_table(m: MeshKit) -> void:
	_little(m, _feast_table, 0.27)


## The guest book on a stand of driftwood. It lies open while there is something new in it, with the ribbon hanging out.
static func _guest_book(m: MeshKit) -> void:
	_book_stand(m)
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(side * 0.165, 0.030, 0), Vector3(0.335, 0.022, 0.44), BOOK_GLAZE, Vector3.ZERO, 0.004)
		m.surf(8, 6, func(u: float, v: float) -> Vector3:  # The pages rise a little from the fold and lie down again at the edge.
			return Vector3(side * lerpf(0.004, 0.315, u), 0.045 + 0.045 * sin(minf(u * 1.25, 1.0) * PI * 0.62) * (1.0 - 0.45 * u), lerpf(-0.20, 0.20, v)), PALE_PAGE, false, side > 0.0)
	for row in 3:
		m.box(Vector3(0.17, 0.082 - 0.002 * row, -0.02 + row * 0.055), Vector3(0.18 - 0.05 * (row % 2), 0.004, 0.012), Color("8a7f86"), Vector3(0, 0, -0.05), 0.0)
	m.ball(Vector3(-0.17, 0.083, -0.03), Vector3(0.075, 0.006, 0.062), Color("d9694a"), 12, 4)  # Somebody's picture.
	for i in 3:
		m.ball(Vector3(-0.17 + (i - 1) * 0.042, 0.089, -0.045), Vector3(0.010, 0.004, 0.038), PALE_PAGE, 6, 4)
	m.tube([Vector3(0.01, 0.07, 0.15), Vector3(0.012, 0.055, 0.23), Vector3(0.03, -0.08, 0.27), Vector3(0.0, -0.17, 0.262)], [0.013, 0.015, 0.016, 0.012], Color("d9694a"), 5, 10)
	m.xf = Transform3D.IDENTITY


static func _guest_book_off(m: MeshKit) -> void:
	_book_stand(m)
	_shut_book(m)
	m.xf = Transform3D.IDENTITY


static func _shut_book(m: MeshKit) -> void:
	m.box(Vector3(0, 0.030, 0), Vector3(0.36, 0.024, 0.46), BOOK_GLAZE.darkened(0.12), Vector3.ZERO, 0.004)
	m.box(Vector3(0.008, 0.072, 0), Vector3(0.33, 0.070, 0.43), PALE_PAGE, Vector3.ZERO, 0.004)
	m.box(Vector3(0, 0.116, 0), Vector3(0.36, 0.024, 0.46), BOOK_GLAZE, Vector3.ZERO, 0.004)
	for i in 5:  # A shell on the front.
		var a := (i - 2) * 0.42
		m.ball(Vector3(sin(a) * 0.055, 0.132, -0.045 * cos(a) + 0.02), Vector3(0.026, 0.014, 0.060), Color("f2b8a0"), 8, 5)
	m.ball(Vector3(0, 0.134, 0.055), Vector3(0.030, 0.014, 0.020), Color("d98a6e"), 8, 5)


## One leg with a few stones round its foot, and a sloping board. What comes after this is drawn lying on the board.
static func _book_stand(m: MeshKit) -> void:
	m.part(1, "post")
	m.tube([Vector3(0, 0, 0), Vector3(0.02, 0.35, 0.01), Vector3(0, 0.74, 0)], [0.062, 0.050, 0.058], WOOD, 9, 8)
	m.part(2, "set")
	for i in 5:
		var a := i * TAU / 5.0 + 0.4
		m.ball(Vector3(cos(a) * 0.115, 0.035, sin(a) * 0.115), Vector3(0.075, 0.055, 0.065), m.vary(Color("b8b2a6"), 0.05), 8, 5, 0.06)
	m.part(3, "lay")
	m.xf = Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, 0.76, 0))
	m.box(Vector3(0, 0, 0), Vector3(0.76, 0.034, 0.52), PALE, Vector3.ZERO, 0.008)
	m.box(Vector3(0, 0.028, 0.255), Vector3(0.76, 0.055, 0.030), DARK_WOOD, Vector3.ZERO, 0.004)
	m.part(4, "hang")


## The guest book without its stand, for the picture of its tab.
static func book_alone() -> ArrayMesh:
	var m := MeshKit.new(3)
	m.xf = Transform3D(Basis(Vector3.RIGHT, 0.75).rotated(Vector3.UP, -0.35), Vector3(0, 0.14, 0))
	_shut_book(m)
	return m.mesh()
