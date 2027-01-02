class_name BuildModels
extends RefCounted
## The things you can make on the bigger terraces, drawn the same way as those in ObjectModels.

const WOOD := Color("a98a66")
const DARK_WOOD := Color("7f624c")
const ROPE := Color("e2cfa4")
const STONE := Color("b8b2a6")
const HEIGHT := {"hut": 2.75, "cottage": 3.1, "perch_post": 1.25, "small_pond": 0.2, "burrow_box": 0.6, "shell_chime": 1.55, "arbour": 2.25, "low_wall": 0.5,
	"steps": 0.1, "little_boat": 0.7, "keepsake_shelf": 1.2, "low_shelf": 0.74, "tall_shelf": 1.66, "wide_shelf": 1.2}
const SEATS := {
	"little_boat": [Vector3(0, 0.33, 0.08), 0.0, "sit"],
	"low_wall": [Vector3(0, 0.13, 0.06), 0.0, "sit"],
	"arbour": [Vector3(0, 0.185, 0.16), 0.0, "sit"],
}
const DOORS := {"hut": Vector3(0, 0, 1.12), "cottage": Vector3(-0.5, 0, 1.18)}  ## The middle of the doorstep.
const PANES := {"hut": [[Vector3(0.78, 1.12, 1.045), Vector3(0.40, 0.46, 0.04)]], "cottage": [[Vector3(0.65, 1.12, 1.115), Vector3(0.62, 0.52, 0.04)], [Vector3(-1.38, 1.12, 1.115), Vector3(0.36, 0.52, 0.04)]]}
const UPSTAIRS := [[Vector3(-0.80, 2.86, 1.115), Vector3(0.56, 0.60, 0.04)], [Vector3(0.80, 2.86, 1.115), Vector3(0.56, 0.60, 0.04)]]  ## The windows of the floor above in a cottage.
const CHIMNEY := {"hut": Vector3(-0.75, 2.75, -0.45), "cottage": Vector3(1.15, 3.1, -0.35)}
## Where things stand on the shelf.
const SHELF := {"keepsake_shelf": [Vector3(-0.20, 1.03, 0), Vector3(0.20, 1.03, 0), Vector3(-0.20, 0.57, 0.02), Vector3(0.20, 0.57, 0.02),
		Vector3(-0.20, 0.13, 0.02), Vector3(0.20, 0.13, 0.02)],  # The two on the lowest board come last, so what stood on the others stays where it was.
	"low_shelf": [Vector3(-0.66, 0.57, 0.02), Vector3(-0.22, 0.57, 0.02), Vector3(0.22, 0.57, 0.02), Vector3(0.66, 0.57, 0.02),
		Vector3(-0.66, 0.13, 0.02), Vector3(-0.22, 0.13, 0.02), Vector3(0.22, 0.13, 0.02), Vector3(0.66, 0.13, 0.02)],
	"tall_shelf": [Vector3(-0.20, 1.49, 0.02), Vector3(0.20, 1.49, 0.02), Vector3(-0.20, 1.03, 0.02), Vector3(0.20, 1.03, 0.02),
		Vector3(-0.20, 0.57, 0.02), Vector3(0.20, 0.57, 0.02), Vector3(-0.20, 0.13, 0.02), Vector3(0.20, 0.13, 0.02)],
	"wide_shelf": [Vector3(-0.66, 1.03, 0.02), Vector3(-0.22, 1.03, 0.02), Vector3(0.22, 1.03, 0.02), Vector3(0.66, 1.03, 0.02),
		Vector3(-0.66, 0.57, 0.02), Vector3(-0.22, 0.57, 0.02), Vector3(0.22, 0.57, 0.02), Vector3(0.66, 0.57, 0.02),
		Vector3(-0.66, 0.13, 0.02), Vector3(-0.22, 0.13, 0.02), Vector3(0.22, 0.13, 0.02), Vector3(0.66, 0.13, 0.02)]}


static var roofed := ""  ## While a house is drawn with a roof of something else (look/models/coat_models.gd): of what.


static func has(id: String) -> bool:
	return HEIGHT.has(id)


## Weathered boards, a steep mossy roof and one window.
static func _hut(m: MeshKit) -> void:
	m.part(0, "set")
	for x: float in [-1.08, 1.08]:
		for z: float in [-0.90, 0.90]:
			m.ball(Vector3(x, 0.02, z), Vector3(0.22, 0.14, 0.22), STONE, 9, 6, 0.06)
	m.box(Vector3(0, 0.03, 1.16), Vector3(0.80, 0.12, 0.34), STONE)
	m.part(1, "post")
	for x: float in [-1.10, 1.10]:
		for z: float in [-0.95, 0.95]:
			m.stick(Vector3(x, 0, z), Vector3(x, 1.80, z), 0.065, DARK_WOOD, 7)
	var boards := Color("8fb0a8")
	m.part(2, "lay")
	for i in 7:
		var y := 0.18 + i * 0.245
		for z: float in [-0.97, 0.97]:
			m.box(Vector3(0, y, z), Vector3(2.18, 0.225, 0.07), m.vary(boards, 0.03), Vector3(0.03 if z > 0 else -0.03, 0, 0), 0.008)
		for x: float in [-1.10, 1.10]:
			m.box(Vector3(x, y, 0), Vector3(0.07, 0.225, 1.92), m.vary(boards, 0.03), Vector3(0, 0, 0.03 if x < 0 else -0.03), 0.008)
	m.part(3, "lay")
	for x: float in [-1.09, 1.09]:
		m.quad(Vector3(x, 1.80, -1.0), Vector3(x, 1.80, 1.0), Vector3(x, 2.52, 0.02), Vector3(x, 2.52, -0.02), boards.darkened(0.05), Vector3.ZERO)
	m.part(4, "lay")
	if roofed != "":
		CoatModels.roof(m, roofed, 1.20, 1.14, 1.78, 2.54)
	for s: float in [-1.0, 1.0] if roofed == "" else []:  # Shingles, row over row.
		for row in 5:
			for i in 9:
				var t := row / 5.0
				m.box(Vector3(-1.16 + i * 0.29 + 0.06 * (row % 2), lerpf(1.78, 2.55, t) + 0.07, s * lerpf(1.10, 0.13, t)), Vector3(0.27, 0.045, 0.34),
						m.vary(Color("a5674a").lerp(Color("7f9152"), 0.55 * float((i * 5 + row * 3) % 7 == 0)), 0.04), Vector3(s * 0.66, 0, 0), 0.010)
	if roofed == "":
		m.tube([Vector3(-1.34, 2.66, 0), Vector3(1.34, 2.66, 0)], [0.07, 0.07], DARK_WOOD, 7, 2)
	m.part(5, "set")
	m.box(Vector3(-0.75, 2.45, -0.45), Vector3(0.34, 0.72, 0.34), STONE)
	m.box(Vector3(-0.75, 2.80, -0.45), Vector3(0.42, 0.08, 0.42), STONE.darkened(0.1))
	m.part(6, "hang")
	_door(m, Vector3(0, 0.08, 1.03), Color("d9694a"))
	_window(m, Vector3(0.78, 1.12, 1.03), 0.40, 0.46)


## Whitewashed stone, a tiled roof, two windows and a box of flowers.
static func _cottage(m: MeshKit) -> void:
	_cottage_below(m)
	_cottage_roof(m, 0.0)


const STOREY := 1.80  ## How much higher the roof of a cottage is with a room under it.
const COTTAGE_WALL := Color("f3e8d4")
const VANE := Vector3(-1.05, 4.76, 0)  ## What the copper vane turns about.


## What each stage of a cottage adds, when it has got as far as `of` (core/loft.gd): the cottage, scaffolding round it, a deck
## in place of the roof, walls with canvas over them, and the roof again, higher up.
static func _cottage_up(m: MeshKit, n: int, of: int) -> void:
	match n:
		1:
			_cottage_below(m)
			if of < Loft.FLOOR:
				_cottage_roof(m, 0.0)
		2:
			if of < Loft.ROOF:
				_scaffold(m, of)
		3: _cottage_deck(m, of == Loft.FLOOR)
		4: _cottage_above(m, of == Loft.WALLS)
		5: _cottage_roof(m, STOREY)


## How much taller this one is than others of its kind: a cottage grows (core/loft.gd).
static func lift(thing: Dictionary) -> float:
	return STOREY if Loft.built(thing) >= Loft.WALLS else 0.0


static func chimney(house: Dictionary) -> Vector3:
	return CHIMNEY[house.id] + Vector3(0, lift(house), 0)


static func _cottage_below(m: MeshKit) -> void:
	m.part(0, "set")
	m.box(Vector3(0, 0.10, 0), Vector3(3.36, 0.34, 2.18), STONE)
	m.box(Vector3(-0.5, 0.03, 1.24), Vector3(0.86, 0.12, 0.34), STONE.lightened(0.08))
	m.part(1, "set")
	m.box(Vector3(0, 1.02, 0), Vector3(3.24, 1.70, 2.08), COTTAGE_WALL)
	for p: Array in [[-1.25, 0.55, 0.20], [1.35, 0.50, 0.16], [0.35, 0.42, 0.17], [1.3, 1.55, 0.15], [-0.95, 1.62, 0.13], [0.15, 1.66, 0.14]]:
		m.box(Vector3(p[0], p[1], 1.04), Vector3(p[2] * 1.7, p[2], 0.03), Color("d6c4a6"), Vector3.ZERO, 0.02)
	m.part(5, "hang")
	_door(m, Vector3(-0.5, 0.10, 1.09), Color("3f7f92"))
	_window(m, Vector3(0.65, 1.12, 1.10), 0.62, 0.52)
	_window(m, Vector3(-1.38, 1.12, 1.10), 0.36, 0.52)
	m.part(6, "hang")
	_flower_box(m, Vector3(0.65, 0.76, 1.20), 0.80)


static func _flower_box(m: MeshKit, at: Vector3, wide: float) -> void:
	m.box(at, Vector3(wide, 0.16, 0.20), WOOD)
	var n := roundi(wide / 0.133)
	for i in n:
		var x := (i - (n - 1) * 0.5) * 0.125
		m.tuft(at + Vector3(x, 0.07, 0), 4, 0.16, Color("5f9a4f"), Color("b7dd86"), 0.03, 0.8)
		m.daisy(at + Vector3(x, 0.21 + 0.02 * (i % 2), 0.03), 0.062, [Color("e8559a"), Color("fbf3e2"), Color("f2c63d")][i % 3], Color("e9a23c"), 7)


## The gables, the tiles and the chimney, so much higher than on a cottage of one storey.
static func _cottage_roof(m: MeshKit, up: float) -> void:
	m.part(2, "lay")
	for x: float in [-1.62, 1.62]:
		m.quad(Vector3(x, 1.86 + up, -1.04), Vector3(x, 1.86 + up, 1.04), Vector3(x, 2.76 + up, 0.02), Vector3(x, 2.76 + up, -0.02), COTTAGE_WALL, Vector3.ZERO)
	m.part(3, "set")
	if roofed != "":
		CoatModels.roof(m, roofed, 1.70, 1.20, 1.80 + up, 2.72 + up)
	for s: float in [-1.0, 1.0] if roofed == "" else []:
		for row in 6:
			for i in 13:
				var t := row / 6.0
				m.tube([Vector3(-1.68 + i * 0.28, lerpf(1.80, 2.72, t) + 0.05 + up, s * lerpf(1.20, 0.18, t) + s * 0.10), Vector3(-1.68 + i * 0.28, lerpf(1.80, 2.72, t) + 0.20 + up, s * lerpf(1.20, 0.18, t) - s * 0.12)], [0.135, 0.125],
						m.vary(Color("c4603f"), 0.045), 7, 1)
	if roofed == "":
		m.tube([Vector3(-1.80, 2.86 + up, 0), Vector3(1.80, 2.86 + up, 0)], [0.10, 0.10], Color("a94f35"), 8, 2)
	m.part(4, "set")
	_cottage_chimney(m, 2.30 + up, 3.145 + up)


static func _cottage_chimney(m: MeshKit, from: float, to: float) -> void:
	m.box(Vector3(1.15, (from + to) * 0.5, -0.35), Vector3(0.40, to - from, 0.40), COTTAGE_WALL.darkened(0.06))
	m.box(Vector3(1.15, to - 0.005, -0.35), Vector3(0.50, 0.09, 0.50), STONE)


## Poles round the house, lashed together, with a ladder and a bucket on a rope.
static func _scaffold(m: MeshKit, of: int) -> void:
	var high := 4.35 if of < Loft.WALLS else 4.05
	m.part(1, "post")
	for x: float in [-1.90, 0.12, 1.90]:
		for z: float in [-1.40, 1.40]:
			m.stick(Vector3(x, 0, z), Vector3(x * 0.995, high + 0.05 * sin(x * 7.0 + z), z * 0.99), 0.05, m.vary(WOOD, 0.05), 7)
	m.part(2, "lay")
	for y: float in [2.12, 3.86]:
		for z: float in [-1.40, 1.40]:
			m.stick(Vector3(-1.97, y, z), Vector3(1.97, y + 0.03, z), 0.042, m.vary(DARK_WOOD, 0.05), 6)
		for x: float in [-1.90, 1.90]:
			m.stick(Vector3(x, y + 0.07, -1.47), Vector3(x, y + 0.05, 1.47), 0.042, m.vary(DARK_WOOD, 0.05), 6)
	m.stick(Vector3(1.90, 2.20, -1.40), Vector3(1.90, 3.80, 1.40), 0.036, m.vary(WOOD, 0.05), 6)
	m.part(3, "rope")
	for x: float in [-1.90, 0.12, 1.90]:
		for z: float in [-1.40, 1.40]:
			for y: float in [2.14, 3.88]:
				m.tube([Vector3(x - 0.07, y - 0.06, z + 0.02 * signf(z)), Vector3(x + 0.07, y + 0.07, z + 0.02 * signf(z))], [0.066, 0.066], ROPE, 7, 1)
	m.part(4, "lay")
	for x: float in [1.12, 1.50]:  # The ladder leans on the beam in front.
		m.stick(Vector3(x, 0, 1.46), Vector3(x, 2.50, 1.44), 0.032, WOOD, 6)
	for i in 8:
		m.stick(Vector3(1.10, 0.26 + i * 0.28, 1.455), Vector3(1.52, 0.26 + i * 0.28, 1.455), 0.022, m.vary(WOOD, 0.05), 5)
	m.part(5, "rope")
	m.tube([Vector3(-1.45, 3.88, 1.40), Vector3(-1.45, 3.05, 1.41)], [0.014, 0.014], ROPE, 5, 1)
	m.tube([Vector3(-1.45, 2.74, 1.41), Vector3(-1.45, 3.0, 1.41)], [0.095, 0.125], Color("5f93a0"), 10, 1)


## The floor above on its beams, which stays to be seen as a band round the house, and a rope round it while it is a deck.
static func _cottage_deck(m: MeshKit, open: bool) -> void:
	m.part(0, "lay")
	m.box(Vector3(0, 1.93, 0), Vector3(3.44, 0.14, 2.28), DARK_WOOD)
	for i in 6:  # The ends of the beams.
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(-1.45 + i * 0.58, 1.90, s * 1.16), Vector3(0.12, 0.12, 0.14), DARK_WOOD.darkened(0.12))
	if not open:
		return
	m.part(1, "lay")
	for i in 9:
		m.box(Vector3(0, 2.02, -1.0 + i * 0.25), Vector3(3.40, 0.05, 0.235), m.vary(Color("d6a262"), 0.05), Vector3.ZERO, 0.004)
	m.part(2, "post")
	for x: float in [-1.62, -0.54, 0.54, 1.62]:
		for z: float in [-1.05, 1.05]:
			m.stick(Vector3(x, 2.0, z), Vector3(x, 2.66, z), 0.038, m.vary(WOOD, 0.04), 6)
	m.part(3, "rope")
	for z: float in [-1.05, 1.05]:
		for i in 3:
			var x := -1.62 + i * 1.08
			m.tube([Vector3(x, 2.60, z), Vector3(x + 0.54, 2.50, z), Vector3(x + 1.08, 2.60, z)], [0.016, 0.016, 0.016], ROPE, 5, 6)
	for x: float in [-1.62, 1.62]:
		m.tube([Vector3(x, 2.60, -1.05), Vector3(x, 2.48, 0), Vector3(x, 2.60, 1.05)], [0.016, 0.016, 0.016], ROPE, 5, 6)
	m.part(4, "set")
	_cottage_chimney(m, 2.0, 2.95)


## Walls and windows upstairs. Until there is a roof a striped canvas hangs over them, on a ridge pole.
static func _cottage_above(m: MeshKit, under_canvas: bool) -> void:
	m.part(0, "set")
	m.box(Vector3(0, 2.0 + (STOREY - 0.14) * 0.5, 0), Vector3(3.24, STOREY - 0.14, 2.08), COTTAGE_WALL)
	for p: Array in [[-1.42, 2.25, 0.15], [0.05, 2.20, 0.17], [1.36, 3.38, 0.16], [-0.35, 3.42, 0.13]]:
		m.box(Vector3(p[0], p[1], 1.04), Vector3(p[2] * 1.7, p[2], 0.03), Color("d6c4a6"), Vector3.ZERO, 0.02)
	m.part(1, "hang")
	for x: float in [-0.80, 0.80]:
		_window(m, Vector3(x, 2.86, 1.10), 0.56, 0.60)
		for s: float in [-1.0, 1.0]:  # Shutters, folded back.
			m.box(Vector3(x + s * 0.50, 2.86, 1.075), Vector3(0.24, 0.72, 0.05), m.vary(Color("3f7f92"), 0.03), Vector3.ZERO, 0.006)
	if not under_canvas:
		_flower_box(m, Vector3(-0.80, 2.42, 1.20), 0.70)
		return
	m.part(2, "post")
	m.stick(Vector3(-1.75, 4.32, 0), Vector3(1.75, 4.32, 0), 0.045, WOOD, 7)
	for x: float in [-1.60, 1.60]:
		m.stick(Vector3(x, 3.55, 0), Vector3(x, 4.36, 0), 0.045, WOOD, 7)
	m.part(3, "drape")
	for s: float in [-1.0, 1.0]:
		m.surf(14, 6, func(u: float, v: float) -> Vector3:
			return Vector3((u - 0.5) * 3.56, lerpf(4.38, 3.58, v) - 0.11 * sin(v * PI) - 0.05 * absf(sin(u * PI * 3.0)) * v, s * v * 1.34),
			func(u: float, _v: float, _p: Vector3) -> Color: return Color("f4ead4") if int(u * 7.0) % 2 == 0 else Color("e2b45c"), false, true)


static var _vanes := {}


## The copper vane: a crab over an arrow that points into the wind, along +x. It turns about its foot, or stands `on` a roof
## in a picture.
static func vane(on := Vector3.ZERO) -> ArrayMesh:
	if not _vanes.has(on):
		var m := MeshKit.new(11)
		m.xf.origin = on
		_draw_vane(m)
		_vanes[on] = m.mesh()
	return _vanes[on]


static func make_all() -> void:
	vane()


static func _draw_vane(m: MeshKit) -> void:
	var copper := Color("c9784a")
	m.tube([Vector3(0, -0.12, 0), Vector3(0, 0.34, 0)], [0.022, 0.018], copper.darkened(0.2), 6, 1)
	m.tube([Vector3(-0.42, 0.34, 0), Vector3(0.42, 0.34, 0)], [0.018, 0.018], copper, 6, 1)
	m.tube([Vector3(0.38, 0.34, 0), Vector3(0.60, 0.34, 0)], [0.075, 0.004], copper, 8, 1)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(-0.42, 0.34 + s * 0.05, 0), Vector3(0.20, 0.10, 0.018), copper.lightened(0.06), Vector3(0, 0, s * -0.35), 0.002)
	m.ball(Vector3(0, 0.50, 0), Vector3(0.20, 0.13, 0.05), copper.lightened(0.05), 14, 8)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.15, 0.54, 0), Vector3(s * 0.27, 0.62, 0), Vector3(s * 0.25, 0.72, 0)], [0.022, 0.026, 0.022], copper, 6, 4)
		m.ball(Vector3(s * 0.23, 0.76, 0), Vector3(0.065, 0.08, 0.03), copper.lightened(0.08), 8, 6)
		m.tube([Vector3(s * 0.06, 0.60, 0), Vector3(s * 0.07, 0.70, 0)], [0.012, 0.010], copper, 5, 1)
		m.ball(Vector3(s * 0.07, 0.71, 0), 0.022, Color("3b2a2a"), 6, 4)
		for i in 3:
			m.tube([Vector3(s * (0.08 + i * 0.05), 0.44, 0), Vector3(s * (0.13 + i * 0.06), 0.37, 0)], [0.012, 0.008], copper, 5, 1)


## A round-topped door with a brass knob. It stands on `at`.
static func _door(m: MeshKit, at: Vector3, c: Color) -> void:
	m.box(at + Vector3(0, 0.74, 0), Vector3(0.70, 1.50, 0.05), DARK_WOOD, Vector3.ZERO, 0.006)
	for i in 4:
		m.box(at + Vector3(-0.21 + i * 0.14, 0.70, 0.035), Vector3(0.132, 1.36, 0.05), m.vary(c, 0.02), Vector3.ZERO, 0.004)
	m.ball(at + Vector3(0.20, 0.70, 0.085), 0.032, Color("e2b154"), 8, 6)


static func _window(m: MeshKit, at: Vector3, wide: float, high: float) -> void:
	m.box(at, Vector3(wide + 0.16, high + 0.16, 0.05), Color("f7efdf"), Vector3.ZERO, 0.004)
	m.glow = 1.0
	m.box(at + Vector3(0, 0, 0.012), Vector3(wide, high, 0.045), Color("56707c"), Vector3.ZERO, 0.0)
	m.glow = 0.0
	m.box(at + Vector3(0, 0, 0.042), Vector3(0.030, high, 0.02), Color("f7efdf"), Vector3.ZERO, 0.0)
	m.box(at + Vector3(0, 0, 0.042), Vector3(wide, 0.030, 0.02), Color("f7efdf"), Vector3.ZERO, 0.0)
	m.box(at + Vector3(0, -high * 0.5 - 0.09, 0.06), Vector3(wide + 0.24, 0.05, 0.14), Color("f7efdf"), Vector3.ZERO, 0.004)


## The windows alone, as they look with somebody in.
static func light(house: Dictionary) -> ArrayMesh:
	var m := MeshKit.new(3)
	for p: Array in PANES[house.id] + (UPSTAIRS if Loft.built(house) >= Loft.WALLS else []):
		m.box(p[0] + Vector3(0, 0, 0.022), p[1] * Vector3(0.96, 0.96, 0.5), Color(1.32, 1.12, 0.62), Vector3.ZERO, 0.0)
		m.box(p[0] + Vector3(0, 0, 0.034), Vector3(0.030, p[1].y, 0.03), Color("f7efdf"), Vector3.ZERO, 0.0)
		m.box(p[0] + Vector3(0, 0, 0.034), Vector3(p[1].x, 0.030, 0.03), Color("f7efdf"), Vector3.ZERO, 0.0)
	return m.mesh()


static func _perch_post(m: MeshKit) -> void:
	m.ball(Vector3(0, 0.04, 0), Vector3(0.22, 0.11, 0.20), STONE, 9, 6, 0.08)
	m.part(1, "post")
	m.tube([Vector3.ZERO, Vector3(0.03, 0.6, 0), Vector3(0, 1.20, 0)], [0.065, 0.055, 0.050], WOOD, 8, 6)
	m.part(2, "lay")
	m.tube([Vector3(-0.36, 1.14, 0), Vector3(0, 1.17, 0), Vector3(0.36, 1.13, 0)], [0.035, 0.045, 0.035], DARK_WOOD, 8, 6)
	m.part(3, "rope")
	for i in 3:
		m.tube([Vector3(-0.07, 1.10 + i * 0.035, 0.065), Vector3(0.07, 1.12 + i * 0.035, 0.065)], [0.012, 0.012], ROPE, 5, 1)


## Still water in a ring of stones, with two lily pads.
static func _small_pond(m: MeshKit) -> void:
	m.part(0, "shape")
	m.ball(Vector3(0, 0.055, 0), Vector3(0.80, 0.037, 0.78), func(_u: float, _v: float, p: Vector3) -> Color:
		var r := Vector2(p.x, p.z).length()
		return Color("2f7f8f").lerp(Color("7fc7c0"), smoothstep(0.45, 0.80, r)), 34, 8)
	m.part(1, "set")
	for i in 17:
		var a := i * TAU / 17.0
		var r := 0.84 + 0.03 * sin(i * 2.0)
		m.ball(Vector3(cos(a) * r, 0.05, sin(a) * r), Vector3(0.155, 0.085 + 0.02 * (i % 3), 0.135), m.vary(STONE, 0.05), 9, 6, 0.05)
	m.part(2, "hang")
	for p: Array in [[0.28, -0.20, 0.17], [-0.05, -0.38, 0.12]]:
		m.ball(Vector3(p[0], 0.093, p[1]), Vector3(p[2], 0.012, p[2]), Color("5fa04a"), 14, 4)
	m.daisy(Vector3(0.30, 0.13, -0.20), 0.10, Color("f7dbe6"), Color("f6d36b"), 9)
	for i in 3:
		m.tuft(Vector3(-0.60 + 0.1 * i, 0.05, -0.62 + 0.03 * i), 6, 0.42, Color("5f9450"), Color("bcd77c"), 0.03, 0.3)


## Half a barrel of a box, turfed over, with a round door the size of a penguin.
static func _burrow_box(m: MeshKit) -> void:
	m.part(1, "lay")
	# Turf down to the ground and out to the edge of its square, so that it grows out of a bank it stands against.
	m.surf(16, 9, func(u: float, v: float) -> Vector3:
		var a := lerpf(-0.12, PI + 0.12, u)
		var z := lerpf(0.36, -0.50, minf(v / 0.8, 1.0))
		var in_ := 1.0 - 0.10 * pow(clampf((v - 0.45) / 0.35, 0.0, 1.0), 2.0)  # A round shoulder towards the back.
		var shut := 1.0 - clampf((v - 0.8) / 0.2, 0.0, 1.0)  # Then the back itself, closed.
		return Vector3(cos(a) * 0.41 * in_ * shut, maxf(0.0, sin(a) * 0.50 * in_ + 0.06) * shut, z), func(u: float, v: float, _p: Vector3) -> Color:
			return Color("8f7a58").lerp(Color("7fa552"), smoothstep(0.08, 0.25, u) * smoothstep(0.92, 0.75, u) * (1.0 if v < 0.8 else 0.75)), false, true)
	m.part(3, "lay")
	m.surf(16, 3, func(u: float, v: float) -> Vector3:
		var a := lerpf(0.0, PI, u)
		return Vector3(cos(a) * 0.385 * v, sin(a) * 0.53 * v, 0.345), WOOD, false, true)
	m.part(4, "shape")
	m.ball(Vector3(0, 0.23, 0.335), Vector3(0.20, 0.225, 0.035), Color("3a2b2b"), 18, 10)
	m.tube(range(14).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 13.0) * 0.205, 0.23 + sin(i * TAU / 13.0) * 0.225, 0.36)), range(14).map(func(_i: int) -> float: return 0.022), DARK_WOOD, 6, 26)
	m.part(5, "hang")
	for i in 16:
		var a := lerpf(0.5, PI - 0.5, (i % 8) / 7.0)
		m.tuft(Vector3(cos(a) * 0.40, sin(a) * 0.50 + 0.05, -0.30 + 0.44 * float(i / 8)), 5, 0.17, Color("6f9a4c"), Color("c9dc8c"), 0.028, 0.8)
	m.box(Vector3(0, 0.02, 0.425), Vector3(0.42, 0.035, 0.13), WOOD)


## Shells on threads under a bent branch.
static func _shell_chime(m: MeshKit) -> void:
	m.ball(Vector3(-0.22, 0.04, 0), Vector3(0.19, 0.11, 0.18), STONE, 9, 6, 0.08)
	m.part(1, "post")
	m.tube([Vector3(-0.22, 0, 0), Vector3(-0.26, 0.8, 0), Vector3(-0.16, 1.42, 0), Vector3(0.10, 1.52, 0), Vector3(0.32, 1.40, 0)], [0.05, 0.045, 0.035, 0.028, 0.018], WOOD, 8, 18)
	m.part(2, "rope")
	m.tube(range(13).map(func(i: int) -> Vector3: return Vector3(0.12 + cos(i * TAU / 12.0) * 0.17, 1.27, sin(i * TAU / 12.0) * 0.17)), range(13).map(func(_i: int) -> float: return 0.013), DARK_WOOD, 6, 24)
	for i in 3:
		var a := i * TAU / 3.0
		m.stick(Vector3(0.12, 1.50, 0), Vector3(0.12 + cos(a) * 0.17, 1.27, sin(a) * 0.17), 0.006, ROPE, 4)
	m.sway = 0.018
	for i in 6:
		m.part(3 + i, "hang")
		var a := i * TAU / 6.0
		var top := Vector3(0.12 + cos(a) * 0.17, 1.26, sin(a) * 0.17)
		var long := 0.34 + 0.09 * (i % 3)
		m.stick(top, top - Vector3(0, long, 0), 0.005, ROPE, 4)
		var c: Color = [Color("f7d9c6"), Color("fbf3e6"), Color("e8a58c")][i % 3]
		m.ball(top - Vector3(0, long * 0.55, 0), Vector3(0.036, 0.030, 0.018), c.darkened(0.06), 9, 6)
		m.surf(10, 5, func(u: float, v: float) -> Vector3:
			var b := lerpf(-1.25, 1.25, u)
			var r := 0.105 * v * (1.0 + 0.05 * cos(u * TAU * 5.0))
			return top + Vector3(sin(b) * r, -long - cos(b) * r, 0.022 * sin(v * PI)), func(u: float, v: float, _p: Vector3) -> Color:
				return c.lerp(Color("d98a70"), 0.35 * (0.5 + 0.5 * cos(u * TAU * 5.0)) * v), false, false)
	m.sway = 0.0


## The board to swing on, which moves: see look/models/home/rest.gd.
static func arbour_swing(m: MeshKit) -> void:
	m.part(4, "rope")
	for x: float in [-0.56, 0.56]:
		m.stick(Vector3(x, 2.08, 0), Vector3(x, 0.43, 0), 0.014, ROPE, 5)
	m.part(5, "lay")
	m.box(Vector3(0, 0.42, 0), Vector3(1.24, 0.06, 0.34), Color("c4b193"))


## Two posts and a lattice with leaves on it.
static func _arbour(m: MeshKit) -> void:
	for x: float in [-0.88, 0.88]:
		m.part(1 if x < 0.0 else 2, "post")
		for z: float in [-0.28, 0.28]:
			m.stick(Vector3(x, 0, z), Vector3(x, 2.02, z), 0.045, WOOD, 7)
		for i in 5:
			m.stick(Vector3(x, 0.45 + i * 0.36, -0.28), Vector3(x, 0.45 + i * 0.36, 0.28), 0.020, WOOD, 5)
	m.part(3, "lay")
	for z: float in [-0.28, 0.28]:
		m.tube([Vector3(-0.96, 2.00, z), Vector3(0, 2.14, z), Vector3(0.96, 2.00, z)], [0.045, 0.050, 0.045], WOOD, 7, 8)
	for i in 8:
		var x := -0.84 + i * 0.24
		m.stick(Vector3(x, 2.12 - 0.09 * absf(x), -0.36), Vector3(x, 2.12 - 0.09 * absf(x), 0.36), 0.022, DARK_WOOD, 5)
	m.part(4, "drape")
	m.sway = 0.012
	for i in 40:
		var side := -1.0 if i % 2 else 1.0
		var t := (i / 2) / 20.0
		var p := Vector3(side * 0.86, 0.25 + t * 3.0, 0.22 * sin(i * 2.4)) if t < 0.6 else Vector3(side * (0.86 - (t - 0.6) * 2.1), 2.18, 0.30 * sin(i * 2.4))
		m.ball(p, Vector3(0.115, 0.075, 0.105), m.vary(Color("5f9a4f"), 0.05), 8, 5, 0.1)
		if i % 4 < 2:
			m.daisy(p + Vector3(side * 0.03, 0.07, 0.07), 0.062, Color("fbf3e2") if i % 3 else Color("f2a6c0"), Color("f2c63d"), 6)
	m.sway = 0.0


## Rounded stones fitted together without mortar. Low enough to sit on.
static func _low_wall(m: MeshKit) -> void:
	for row in 3:
		m.part(row, "set")
		for i in 3:
			var x := -0.31 + i * 0.31 + (0.10 if row == 1 else 0.0) - (0.05 if row == 1 and i == 2 else 0.0)
			m.ball(Vector3(x * (0.96 if row < 2 else 0.98), 0.08 + row * 0.145, 0.02 * sin(i * 2.0 + row)), Vector3(0.158, 0.095, 0.165 - 0.012 * row), m.vary(STONE.lerp(Color("cdbb9c"), 0.4 * float((i + row) % 2)), 0.04), 12, 8, 0.04)


static func _steps(m: MeshKit) -> void:
	for i in 3:
		m.part(i, "set")
		m.box(Vector3(0.02 * sin(i * 2.0), 0.022, -0.32 + i * 0.32), Vector3(0.90, 0.07, 0.28), m.vary(Color("c3bba9"), 0.03), Vector3(0, 0.03 * (i - 1), 0), 0.014)


## A rowing boat that is resting. Dry underneath, and the right height to sit on.
static func _little_boat(m: MeshKit) -> void:
	m.part(0, "set")
	for x: float in [-0.55, 0.55]:
		m.stick(Vector3(x, 0.05, -0.36), Vector3(x, 0.05, 0.36), 0.055, DARK_WOOD, 7)
	m.part(1, "lay")
	m.surf(24, 14, func(u: float, v: float) -> Vector3:
		var ends := absf(u - 0.5) * 2.0
		var w := 0.43 * pow(maxf(0.0, 1.0 - pow(ends, 2.8)), 0.6)
		var a := (v - 0.5) * PI
		return Vector3((u - 0.5) * 1.86, 0.08 + cos(a) * 0.52 * (1.0 - 0.35 * pow(ends, 3.0)), sin(a) * w - 0.03), func(_u: float, v: float, p: Vector3) -> Color:
			var plank := 0.5 + 0.5 * sin(v * PI * 9.0)
			return Color("f3ead8") if p.y < 0.17 else Color("3f8a96").darkened(0.12 * plank), false, true)
	m.part(2, "lay")
	m.tube([Vector3(-0.90, 0.32, 0), Vector3(-0.55, 0.57, 0), Vector3(0, 0.62, 0), Vector3(0.55, 0.57, 0), Vector3(0.90, 0.32, 0)], [0.022, 0.030, 0.032, 0.030, 0.022], Color("e9c16a"), 7, 14)
	m.part(3, "hang")
	m.stick(Vector3(-0.62, 0.03, 0.42), Vector3(0.50, 0.05, 0.44), 0.020, WOOD, 6)
	m.box(Vector3(0.62, 0.05, 0.435), Vector3(0.28, 0.022, 0.11), WOOD, Vector3.ZERO, 0.006)


static func _keepsake_shelf(m: MeshKit) -> void:
	_boards(m, 0.98, [0.10, 0.54, 1.00])


static func _low_shelf(m: MeshKit) -> void:
	_boards(m, 1.86, [0.10, 0.54])


static func _tall_shelf(m: MeshKit) -> void:
	_boards(m, 0.98, [0.10, 0.54, 1.00, 1.46])


static func _wide_shelf(m: MeshKit) -> void:
	_boards(m, 1.86, [0.10, 0.54, 1.00])


## Boards on posts, with a painted one along the back of the top.
static func _boards(m: MeshKit, wide: float, at: Array[float]) -> void:
	var top: float = at[-1] + 0.20
	for s: float in [-1.0, 1.0] if wide < 1.2 else [-1.0, 0.0, 1.0]:
		var x := s * (wide * 0.5 - 0.07)
		m.part(1 if s < 0.0 else 2, "post")
		m.stick(Vector3(x, 0, -0.10), Vector3(x, top, -0.10), 0.035, DARK_WOOD, 7)
		if s != 0.0:
			m.stick(Vector3(x, 0, 0.14), Vector3(x, top - 0.18, 0.12), 0.030, DARK_WOOD, 7)
	for i in at.size():
		m.part(3 + i, "lay")
		m.box(Vector3(0, at[i], 0.02), Vector3(wide, 0.05, 0.34) if i else Vector3(wide - 0.06, 0.05, 0.30), Color("c4a57c") if i else Color("b0926b"))
	m.box(Vector3(0, top - 0.04, -0.12), Vector3(wide, 0.10, 0.03), Color("4f7f86"))

