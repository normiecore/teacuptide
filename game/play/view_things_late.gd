class_name ViewThingsLate
extends RefCounted
## Things for the scenes of parts 4 and 5. See play/view_things.gd.

const ALL := ["earth", "moon", "plates", "plate", "plate_sid", "sheet", "stove", "match", "wet_cup", "label_shut", "label_half", "label", "down_string", "lamp_lit", "door", "cake", "crack", "plaster", "small_cup", "shell_first", "shell_two", "spare_shell", "old_shell", "chalk", "wall", "roof_half", "boat_walls", "case", "bowler", "cap", "ladder", "pile", "umbrella", "bag", "shirt", "coat", "blanket", "window_light", "wrapped", "wrap", "sign", "glint"]
const LIES := Transform3D(Basis(Vector3.RIGHT, -1.25), Vector3(0, 0.03, 0))
const BROWN := Color("9a6a45")

static var _made := {}


static func has(id: String) -> bool:
	return id in ALL


static func mesh(id: String) -> Mesh:
	if id == "shell_two":
		return Sculpt.mesh("shell_two_body")
	if id == "shell_first":
		return Sculpt.mesh("crab_shell")
	if not _made.has(id):
		var m := MeshKit.new(hash(id) % 1000)
		Callable(ViewThingsLate, "_" + id).call(m)
		_made[id] = m.mesh()
	return _made[id]


## Loose earth that somebody pushes up from below.
static func _earth(m: MeshKit) -> void:
	m.stuff = "soil"
	m.ball(Vector3(0, 0, 0), Vector3(0.26, 0.15, 0.22), Color("6f4f38"), 16, 9, 0.16)
	for i in 14:
		var a := i * 2.4
		var r := 0.16 + 0.15 * fposmod(i * 0.37, 1.0)
		m.ball(Vector3(cos(a) * r, 0.05 * fposmod(i * 0.61, 1.0), sin(a) * r), 0.03 + 0.025 * fposmod(i * 0.77, 1.0), m.vary(Color("7d5a3f"), 0.06), 7, 5, 0.15)
	m.stuff = ""


static func _moon(m: MeshKit) -> void:
	m.keep_shape = true
	m.glow = 1.0
	m.ball(Vector3.ZERO, Vector3(1.0, 1.0, 0.1), Color("fbf7e6"), 30, 14)
	m.glow = 0.0


static func _dish(m: MeshKit, at: Vector3, r: float, color: Color) -> void:
	m.stuff = "thrown"
	HomeKit.turned(m, at, [[0.0, 0.0], [0.0, r * 0.55], [0.012, r * 0.72], [0.030, r], [0.036, r * 0.98], [0.018, r * 0.66], [0.014, 0.0]], color, 26)
	m.stuff = ""


## Ten, one on another, none of them quite straight. Each has the mark of a paw under its rim.
static func _plates(m: MeshKit) -> void:
	for i in 10:
		_dish(m, Vector3(0.008 * sin(i * 2.3), i * 0.019, 0.008 * cos(i * 1.7)), 0.135, m.vary(BROWN, 0.05))


static func _plate(m: MeshKit) -> void:
	_dish(m, Vector3.ZERO, 0.135, BROWN)
	for i in 4:  # The paw.
		m.ball(Vector3(-0.030 + 0.020 * i, 0.033, 0.106 - 0.004 * absf(i - 1.5)), Vector3(0.007, 0.003, 0.009), BROWN.darkened(0.35), 7, 4)


## One of his own: enamel, chipped, and not a pair with anything.
static func _plate_sid(m: MeshKit) -> void:
	_dish(m, Vector3.ZERO, 0.125, Color("dfe3dd"))
	m.tube(range(25).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 24.0) * 0.124, 0.035, sin(i * TAU / 24.0) * 0.124)), range(25).map(func(_i: int) -> float: return 0.005), Color("37598a"), 5, 24)


## Held by its corners, as it is about to be pegged.
static func _sheet(m: MeshKit) -> void:
	m.stuff = "cloth"
	m.surf(18, 14, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 0.95, -v * 0.95 - 0.04 * sin(u * PI), 0.035 * sin(u * 9.0) * v), CoveModels.LINEN, false, false)
	m.stuff = ""


## Hetty's: black iron, with a door that is open.
static func _stove(m: MeshKit) -> void:
	m.stuff = "iron"
	m.box(Vector3(0, 0.38, 0), Vector3(0.80, 0.62, 0.55), Color("3d3b42"), Vector3.ZERO, 0.02)
	m.box(Vector3(0, 0.72, 0), Vector3(0.90, 0.07, 0.64), Color("4b4950"), Vector3.ZERO, 0.015)
	for x: float in [-0.33, 0.33]:
		for z: float in [-0.2, 0.2]:
			m.stick(Vector3(x, 0, z), Vector3(x, 0.10, z), 0.03, Color("3d3b42"))
	m.tube([Vector3(0.22, 0.72, -0.12), Vector3(0.22, 2.2, -0.12)], [0.07, 0.07], Color("3d3b42"), 10, 2)
	m.box(Vector3(0, 0.40, 0.275), Vector3(0.44, 0.34, 0.02), Color("17120f"), Vector3.ZERO, 0.005)
	m.stuff = "brass"
	m.tube([Vector3(-0.40, 0.66, 0.33), Vector3(0.40, 0.66, 0.33)], [0.014, 0.014], HomeKit.BRASS, 6, 1)
	m.stuff = ""


static func _match(m: MeshKit) -> void:
	HomeKit.flame(m, Vector3.ZERO, 0.07)


static func _wet_cup(m: MeshKit) -> void:
	CupboardModels.cup(m, 0.24)


static func _label_shut(m: MeshKit) -> void:
	m.stuff = "cloth"
	for i in 3:
		m.box(Vector3(0, 0.006 * i, 0), Vector3(0.075 - 0.002 * i, 0.005, 0.045), Color("efe2c0").darkened(0.05 * i), Vector3(0, 0.02 * i, 0), 0.001)
	m.stuff = "leaf"
	m.tube([Vector3(0, 0.02, -0.03), Vector3(0.004, 0.022, 0.0), Vector3(0, 0.02, 0.03)], [0.006, 0.008, 0.006], Color("55703e"), 5, 6)
	m.stuff = ""


## Somebody's writing, small and exact, on a card that has been folded twice. It lies on the ground, and is read from +z.
static func _label(m: MeshKit) -> void:
	m.xf = LIES
	_card(m, 0.0)
	var ink := Color("2c2a3a")
	var on := func(p: Vector2) -> Callable: return func(x: float, y: float, high: float) -> Vector3: return Vector3(x + p.x, y + p.y, 0.0030 + high)
	CarvedLetters.write(m, "IS THIS", Vector2(0.150, 0.034), 0.0006, ink, on.call(Vector2(0, 0.024)))
	CarvedLetters.write(m, "ANYBODY'S", Vector2(0.185, 0.034), 0.0006, ink, on.call(Vector2(-0.010, -0.024)))
	var hook := range(9).map(func(i: int) -> Vector2: return Vector2(0.097 - cos(i * 0.52) * 0.0075, -0.0165 + sin(i * 0.52) * 0.0075 - 0.0010 * maxf(0.0, i - 6.0)))
	hook.append(Vector2(0.097, -0.0295))
	Relief.stroke(m, hook, 0.0020, 0.0006, ink, on.call(Vector2.ZERO))
	m.ball(Vector3(0.097, -0.0365, 0.0034), Vector3(0.0024, 0.0024, 0.0006), ink, 8, 4)


## The same, half open: its two outer thirds still stand up.
static func _label_half(m: MeshKit) -> void:
	m.xf = LIES
	_card(m, 1.1)


static func _card(m: MeshKit, bent: float) -> void:
	m.stuff = ""
	m.glow = 0.25
	var fold := 0.075
	m.surf(12, 4, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 0.25
		var out := maxf(0.0, absf(x) - fold * 0.5)
		var flat_ := minf(absf(x), fold * 0.5)
		return Vector3(signf(x) * (flat_ + out * cos(bent)), (v - 0.5) * 0.115, out * sin(bent) + 0.0025), func(u: float, _v: float, _p: Vector3) -> Color:
			var crease := smoothstep(0.018, 0.0, absf(absf(u - 0.5) * 0.25 - fold * 0.5) * 4.0)
			return Color("fbf3df").darkened(0.16 * crease), false, false)
	m.glow = 0.0
	m.surf(1, 1, func(u: float, v: float) -> Vector3: return Vector3((0.5 - u) * fold, (v - 0.5) * 0.115, 0.0), Color("dccfae"), false, false)
	m.stuff = ""


## From the tip of the rod down to the sea.
static func _down_string(m: MeshKit) -> void:
	m.stuff = "rope"
	m.tube([Vector3.ZERO, Vector3(0, -7.0, 0)], [0.006, 0.006], Color("e6dcc4"), 5, 1)
	m.stuff = ""


static func _lamp_lit(m: MeshKit) -> void:
	OldHouseModels.lamp(m, true)


static func _door(m: MeshKit) -> void:
	OldHouseModels.door(m)


static func _cake(m: MeshKit) -> void:
	_dish(m, Vector3.ZERO, 0.20, Color("e9e2d0"))
	m.stuff = "smooth"
	m.tube([Vector3(0, 0.02, 0), Vector3(0, 0.12, 0)], [0.145, 0.140], Color("c98a4e"), 24, 1)
	m.stuff = "smooth"
	m.ball(Vector3(0, 0.12, 0), Vector3(0.148, 0.030, 0.148), Color("fbeedd"), 24, 8)
	for i in 6:
		m.ball(Vector3(cos(i * TAU / 6.0) * 0.095, 0.15, sin(i * TAU / 6.0) * 0.095), 0.018, Color("c9473a"), 8, 6)
	m.stuff = ""


## A crack that has run along a wall. It faces +z.
static func _crack(m: MeshKit) -> void:
	var path := range(15).map(func(i: int) -> Vector3: return Vector3(-0.9 + i * 0.13, 0.10 * sin(i * 2.1) + 0.05 * sin(i * 5.3) - 0.03 * i, 0))
	m.tube(path, range(15).map(func(i: int) -> float: return 0.020 * sin((i + 0.6) / 15.6 * PI) + 0.003), Color("2c2230"), 5, 28)
	for i: int in [4, 8, 11]:
		m.tube([path[i], path[i] + Vector3(0.09, 0.13 if i % 2 else -0.13, 0), path[i] + Vector3(0.14, 0.25 if i % 2 else -0.22, 0)], [0.011, 0.007, 0.002], Color("2c2230"), 5, 6)


static func _plaster(m: MeshKit) -> void:
	for i in 7:
		m.ball(Vector3(0.05 * sin(i * 2.4), 0.05 * i, 0.05 * cos(i * 2.4)), Vector3(0.022, 0.014, 0.018) * (1.0 + 0.3 * (i % 3)), Color("f4ecdc"), 6, 4, 0.2)


static func _small_cup(m: MeshKit) -> void:
	CupboardModels.cup(m, 0.13)


static func _spare_shell(m: MeshKit) -> void:
	m.stuff = "spiral_shell"
	for i in 5:
		var k := pow(0.66, i)
		m.ball(Vector3(0.0, 0.085 * k + 0.02, 0.02) + Vector3(0.10, 0.045, -0.06) * (1.0 - k) * 2.0, Vector3(0.105, 0.095, 0.100) * k, Color("e6b58c") if i % 2 else Color("f3dfc0"), 16, 10)
	m.stuff = ""
	m.ball(Vector3(0, 0.075, 0.095), Vector3(0.062, 0.055, 0.025), Color("7a4a50"), 12, 6)


static func _old_shell(m: MeshKit) -> void:
	OldShell.draw(m, m, Vector3.ZERO, "wild")
	# The whole of the mouth, dark inside, down to the grass: round her door the sand hadn't come yet.
	var side := OldShell.MOUTH.cross(Vector3.UP)
	var middle := OldShell.MOUTH * 4.82 + Vector3(0, 1.30, 0)
	m.keep_shape = true
	m.stuff = ""
	m.glow = -1.75
	m.surf(28, 6, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		return middle - OldShell.MOUTH * 0.26 * maxf(0.0, sin(a)) * v + side * cos(a) * 1.12 * v + Vector3(0, sin(a) * 1.16 * v, 0), func(_u: float, v: float, _p: Vector3) -> Color: return Color("1f1a1e").lerp(Color("5a4640"), smoothstep(0.7, 1.0, v)), true)
	m.glow = 0.0
	m.stuff = "spiral_shell"
	var lip := []
	for i in 9:
		var a := lerpf(PI, TAU, i / 8.0)
		lip.append(middle + side * cos(a) * 1.14 + Vector3(0, sin(a) * 1.18, 0))
	m.tube(lip, [0.17, 0.17, 0.17, 0.17, 0.17, 0.17, 0.17, 0.17, 0.17], Color("ecdccb"), 8, 14)
	m.stuff = ""


## A mark of chalk, as high as somebody is. It faces +z.
static func _chalk(m: MeshKit) -> void:
	m.glow = 0.6
	m.box(Vector3.ZERO, Vector3(0.42, 0.022, 0.006), Color("fbf7ea"), Vector3(0, 0, 0.03), 0.0)
	m.glow = 0.0


## Boards with the older marks, one under the other.
static func _wall(m: MeshKit) -> void:
	m.stuff = "wood"
	for i in 9:
		m.box(Vector3(-1.6 + i * 0.4, 1.2, -0.05), Vector3(0.385, 2.6, 0.06), m.vary(Color("7d6854"), 0.07), Vector3.ZERO, 0.006)
	m.stuff = ""
	m.glow = 0.5
	for i in 5:
		m.box(Vector3(0.08 + 0.02 * sin(i * 3.0), 0.16 + i * 0.13, -0.010), Vector3(0.34, 0.016, 0.006), Color("e8e2d2"), Vector3(0, 0, 0.05 * sin(i * 5.0)), 0.0)
	m.glow = 0.0


## Half of a roof, that slopes down to +x from the ridge over its middle.
static func _roof_half(m: MeshKit) -> void:
	m.stuff = "wood"
	for i in 9:
		m.box(Vector3(1.25, 0.62 + 0.02 * (i % 2), -2.0 + i * 0.5), Vector3(2.9, 0.07, 0.47), m.vary(Color("7a6350"), 0.07), Vector3(0, 0, -0.46), 0.006)
	m.stuff = ""


static func _boat_walls(m: MeshKit) -> void:
	m.stuff = "wood"
	for i in 10:
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(s * 2.35, 1.35, -2.1 + i * 0.47), Vector3(0.08, 2.7 + 0.08 * sin(i * 4.0), 0.44), m.vary(Color("6a564a"), 0.06), Vector3.ZERO, 0.006)
			m.box(Vector3(-2.12 + i * 0.47, 1.35, s * 2.3), Vector3(0.44, 2.7 + 0.08 * sin(i * 3.0), 0.08), m.vary(Color("6a564a"), 0.06), Vector3.ZERO, 0.006)
	m.stuff = ""


static func _case(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.box(Vector3(0, -0.20, 0), Vector3(0.16, 0.28, 0.42), Color("8f5f3d"), Vector3.ZERO, 0.02)
	m.stuff = "brass"
	m.tube([Vector3(0, -0.06, -0.08), Vector3(0, 0.0, -0.05), Vector3(0, 0.0, 0.05), Vector3(0, -0.06, 0.08)], [0.012, 0.014, 0.014, 0.012], Color("6b4a35"), 6, 8)
	m.stuff = ""


## His other hat, and the one under it.
static func _bowler(m: MeshKit) -> void:
	m.stuff = "cloth"
	m.ball(Vector3(0, 0.0, 0), Vector3(0.40, 0.022, 0.36), Color("3f4652"), 24, 5)
	m.ball(Vector3(0, 0.03, 0), Vector3(0.265, 0.235, 0.255), Color("4a5260"), 22, 10)
	m.tube([Vector3(0, 0.01, 0), Vector3(0, 0.06, 0)], [0.272, 0.268], Color("a83f30"), 22, 1)
	m.stuff = ""


static func _cap(m: MeshKit) -> void:
	var tweed := Color("8a7460")
	m.stuff = "cloth"
	m.ball(Vector3(0, 0.075, -0.020), Vector3(0.372, 0.115, 0.350), func(u: float, v: float, _p: Vector3) -> Color: return tweed.lightened(0.10) if (roundi(u * 16.0) + roundi(v * 7.0)) % 2 else tweed, 16, 7)
	m.ball(Vector3(0, 0.012, 0.275), Vector3(0.225, 0.030, 0.150), tweed.darkened(0.16), 12, 5)
	m.stuff = ""


## It goes up out of the picture, and leans away from -z.
static func _ladder(m: MeshKit) -> void:
	m.stuff = "wood"
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.27, -0.1, 0), Vector3(s * 0.27, 7.5, 0.9), 0.038, Color("b08a62"), 8)
	for i in 25:
		var k := (i + 0.6) / 25.0
		m.stick(Vector3(-0.27, k * 7.4, k * 0.888), Vector3(0.27, k * 7.4, k * 0.888), 0.024, Color("c49c70"), 7)
	m.stuff = ""


## An armful, folded.
static func _pile(m: MeshKit) -> void:
	m.stuff = "cloth"
	for i in 5:
		m.box(Vector3(0.008 * sin(i * 2.0), 0.02 + i * 0.045, 0), Vector3(0.42 - 0.02 * (i % 2), 0.042, 0.26), [CoveModels.LINEN, CoveModels.SEA, CoveModels.LINEN, CoveModels.MUSTARD, CoveModels.LINEN][i], Vector3.ZERO, 0.014)
	m.stuff = ""


static func _umbrella(m: MeshKit) -> void:
	m.stick(Vector3(0, 0, 0), Vector3(0, 0.95, 0), 0.014, Color("7d5a3f"), 7)
	m.stuff = "cloth"
	m.surf(24, 6, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := 0.62 * sin(v * PI * 0.5) * (1.0 - 0.05 * absf(sin(a * 4.0)) * v)
		return Vector3(cos(a) * r, 0.68 + 0.27 * cos(v * PI * 0.5), sin(a) * r), func(u: float, _v: float, _p: Vector3) -> Color: return CoveModels.SEA if int(u * 8.0) % 2 else CoveModels.LINEN, false, false)
	m.stuff = ""


static func _bag(m: MeshKit) -> void:
	m.stuff = "cloth"
	m.ball(Vector3(0, 0.15, 0), Vector3(0.20, 0.16, 0.13), Color("8a6a4c"), 16, 9)
	m.tube([Vector3(-0.10, 0.27, 0), Vector3(-0.06, 0.38, 0), Vector3(0.06, 0.38, 0), Vector3(0.10, 0.27, 0)], [0.014, 0.014, 0.014, 0.014], Color("6b4a35"), 6, 10)
	m.stuff = ""


static func _shirt(m: MeshKit) -> void:
	m.stuff = "cloth"
	var stripes := func(_u: float, _v: float, p: Vector3) -> Color: return CoveModels.SEA if fposmod(p.y, 0.09) < 0.045 else CoveModels.LINEN
	m.surf(20, 44, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var wide := lerpf(0.16, 0.20, minf(v * 5.0, 1.0))
		return Vector3(cos(a) * wide, 0.06 - 0.44 * v, sin(a) * 0.035 + 0.008 * sin(cos(a) * 9.0) * v), stripes, true)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.14, 0.0, 0), Vector3(s * 0.24, -0.08, 0), Vector3(s * 0.29, -0.20, 0.01)], [0.060, 0.056, 0.052], stripes, 9, 18)
	m.stuff = ""


## On a peg, by its loop.
static func _coat(m: MeshKit) -> void:
	m.stuff = "cloth"
	m.surf(20, 10, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var wide := lerpf(0.06, 0.24, sqrt(v)) * (1.0 + 0.06 * sin(a * 5.0) * v)
		return Vector3(cos(a) * wide, -0.72 * v, sin(a) * wide * 0.45 + 0.07), Color("e0a02c"), true)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.10, -0.10, 0.08), Vector3(s * 0.22, -0.28, 0.09), Vector3(s * 0.25, -0.50, 0.10)], [0.065, 0.062, 0.058], Color("d99626"), 10, 6)
	m.stuff = ""


static func _blanket(m: MeshKit) -> void:
	m.stuff = "cloth"
	m.surf(16, 12, func(u: float, v: float) -> Vector3:
		var z := (v - 0.5) * 0.94
		return Vector3((u - 0.5) * 0.95, 0.20 * sqrt(maxf(0.0, 1.0 - pow(z / 0.47, 4.0))) + 0.012 * sin(u * 17.0), z), func(u: float, _v: float, _p: Vector3) -> Color: return Color("b9573f") if int(u * 8.0) % 2 else Color("e8dcc0"), false, false)
	m.stuff = ""


## Over the window of the first house in the cove, when somebody lights it.
static func _window_light(m: MeshKit) -> void:
	m.glow = 1.0
	m.box(Vector3.ZERO, Vector3(0.50, 0.50, 0.03), Color("ffd58c"), Vector3.ZERO, 0.0)
	m.glow = 0.0
	m.stick(Vector3(0, -0.25, 0.025), Vector3(0, 0.25, 0.025), 0.016, CoveModels.LINEN, 4)
	m.stick(Vector3(-0.25, 0, 0.025), Vector3(0.25, 0, 0.025), 0.016, CoveModels.LINEN, 4)


## The long board in its sheet, tied with a peg bag's string.
static func _wrapped(m: MeshKit) -> void:
	m.stuff = "cloth"
	m.surf(14, 24, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		return Vector3(cos(a) * 0.075, sin(a) * 0.36 * (1.0 + 0.04 * sin(v * 31.0)), (v - 0.5) * 2.1), CoveModels.LINEN, true)
	m.stuff = "rope"
	for z: float in [-0.6, 0.6]:
		m.box(Vector3(0, 0, z), Vector3(0.17, 0.76, 0.03), Color("b9573f"), Vector3.ZERO, 0.008)
	m.stuff = ""


## The same sheet over the sign where it stands.
static func _wrap(m: MeshKit) -> void:
	m.stuff = "cloth"
	m.surf(30, 14, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var fold := 1.0 + 0.10 * sin(a * 9.0) * v
		return Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.5) * 1.02 * fold, 1.46 - 1.02 * v, signf(sin(a)) * pow(absf(sin(a)), 0.5) * 0.14 * fold + 0.02), CoveModels.LINEN, true)
	m.box(Vector3(0, 1.46, 0.02), Vector3(2.0, 0.02, 0.26), CoveModels.LINEN, Vector3.ZERO, 0.01)
	m.stuff = ""


static func _sign(m: MeshKit) -> void:
	load("res://look/models/home/island.gd")._somebody_sign(m)


## Somebody small in a red scarf, upside down, as she is seen in an eye. It faces +z.
static func _glint(m: MeshKit) -> void:
	m.ball(Vector3(0, 0.02, 0), Vector3(0.055, 0.075, 0.006), Color("3f83a8"), 14, 8)
	m.ball(Vector3(0, -0.085, 0), Vector3(0.050, 0.046, 0.006), Color("f2cda4"), 14, 8)
	m.ball(Vector3(0, -0.112, 0.002), Vector3(0.054, 0.030, 0.006), Color("d2513f"), 14, 8)
	m.stick(Vector3(0.05, 0.0, 0), Vector3(0.10, -0.09, 0), 0.010, Color("f2cda4"), 6)
