class_name PatchModels
extends RefCounted
## What grows back ashore (core/patches.gd), each in two parts: what always stands there, and what can be taken from it.
## Plants are those that grow at home. Nothing here is fine enough to need a simpler copy by hand.

const FINE := 0.016  ## How far a wild plant may be from the one at home, in metres. River Mouth has little to spare.

const OURS := ["driftwood", "fibre", "shells", "clay", "glass", "copper", "reeds", "wax", "salt", "sandstone", "bark", "mussels", "seaweed", "pot_fish", "ship_wheel", "ship_window", "copper_crab"]

static var _made := {}


static func stem(kind: String) -> Mesh:
	return _part(kind, "stem")


static func gift(kind: String) -> Mesh:
	return _part(kind, "gift")


## Where the star goes over it.
static func high(kind: String) -> float:
	var own := {"driftwood": 0.62, "fibre": 0.85, "shells": 0.42, "clay": 0.52, "glass": 0.40, "copper": 0.62, "reeds": 1.15, "wax": 0.62, "salt": 0.40, "sandstone": 0.56, "bark": 0.72, "mussels": 0.56, "seaweed": 0.50, "pot_fish": 0.30, "ship_wheel": 1.05, "ship_window": 0.95, "copper_crab": 1.0}
	if Favours.is_lost(kind):
		return 0.55
	return own[kind] if own.has(kind) else PlantModels.height(kind, 2) + 0.1


static func make_all() -> void:
	for kind: String in OURS:
		for part: String in ["stem", "gift"]:
			_part(kind, part)
	rough()
	tuft()
	bare_ground()


static func _part(kind: String, part: String) -> Mesh:
	var key := kind + part
	if not _made.has(key):
		if Favours.is_lost(kind):
			_made[key] = LostModels.draw(kind).mesh()
		elif kind in OURS:
			_made[key] = Callable(PatchModels, "_%s_%s" % [kind, part]).call().mesh()
		else:
			_made[key] = Nature.simpler(PlantModels.gift(kind) if part == "gift" else PlantModels.body(kind, 2), FINE)
			if part == "stem":
				_made[key] = unplanted(_made[key])
	return _made[key]


## The same without the earth it would have been set in. Dug earth at its foot is how a plant of the player's own is known.
static func unplanted(whole: Mesh) -> Mesh:
	var parts := PlantModels.without_soil(Better.parts_of(whole))
	return MeshKit._only(parts[0], parts[0][Mesh.ARRAY_INDEX])


## The rough grass round the foot of a wild plant.
static func rough() -> Mesh:
	if not _made.has("rough"):
		var m := MeshKit.new(91)
		for i in 7:
			var a := i * TAU / 7.0 + 0.2
			m.tuft(Vector3(cos(a) * 0.27, 0.0, sin(a) * 0.24), 5, 0.17 + 0.035 * (i * 3 % 4), Color("71803f"), Color("c3bd72"), 0.03, 0.8)
		_made.rough = m.mesh()
	return _made.rough


## A little wool that somebody left on a bush.
static func tuft() -> Mesh:
	if not _made.has("tuft"):
		var m := MeshKit.new(93)
		m.stuff = "cloth"
		m.glow = Figure.FACE
		for i in 7:
			var a := i * 2.4
			var r := 0.0 if i == 0 else 0.062 + 0.006 * i
			var big := 0.085 if i == 0 else 0.052 - 0.002 * i
			m.ball(Vector3(cos(a) * r, 0.014 * (i % 3), sin(a) * r), Vector3(1.0, 0.8, 1.0) * big, m.vary(Color("fff9ea"), 0.02), 6, 4, 0.03)
		for i in 3:  # Threads that hang from it.
			var a := i * 2.1 + 0.4
			var out := Vector3(cos(a), 0, sin(a)) * 0.10
			m.tube([out * 0.6, out + Vector3(0, -0.07, 0), out * 1.25 + Vector3(0, -0.15, 0)], [0.016, 0.011, 0.003], Color("f7efdc"), 4, 3)
		_made.tuft = m.mesh()
	return _made.tuft


## Ground that something was dug out of: loose earth, a little hollow, with grass already coming in at its edge.
static func bare_ground() -> Mesh:
	if not _made.has("bare"):
		var m := MeshKit.new(92)
		for i in 9:
			var a := i * TAU / 9.0
			m.ball(Vector3(cos(a) * 0.25, 0.0, sin(a) * 0.22), Vector3(0.11, 0.045 + 0.012 * (i % 3), 0.10), m.vary(Color("7a5b3e"), 0.06), 7, 3, 0.06)
		m.ball(Vector3(0, -0.01, 0), Vector3(0.24, 0.035, 0.21), Color("5b4330"), 10, 3, 0.04)
		for i in 3:
			var a := i * 2.3 + 0.5
			m.tuft(Vector3(cos(a) * 0.33, 0.0, sin(a) * 0.29), 4, 0.12, Color("71803f"), Color("c3bd72"), 0.025, 0.8)
		_made.bare = m.mesh()
	return _made.bare


## The bleached root of a whole tree, half sunk, that the sea leaves branches against.
static func _driftwood_stem() -> MeshKit:
	var m := MeshKit.new(71)
	var c := Color("a08e76")
	m.tube([Vector3(-0.62, 0.02, -0.22), Vector3(-0.2, 0.17, -0.26), Vector3(0.28, 0.22, -0.28), Vector3(0.55, 0.40, -0.30)], [0.10, 0.13, 0.12, 0.07], c, 8, 8)
	for r: Array in [[Vector3(0.80, 0.55, -0.14)], [Vector3(0.72, 0.30, -0.52)], [Vector3(0.62, 0.68, -0.40)]]:
		m.tube([Vector3(0.45, 0.33, -0.29), (r[0] as Vector3).lerp(Vector3(0.45, 0.33, -0.29), 0.4) + Vector3(0, 0.03, 0), r[0]], [0.06, 0.04, 0.012], c.lightened(0.08), 6, 4)
	return m


## Branches the size and colour of those lying loose.
static func _driftwood_gift() -> MeshKit:
	var m := MeshKit.new(72)
	for b: Array in [[Vector3(-0.50, 0.07, 0.10), Vector3(0.40, 0.08, 0.22), 0.075], [Vector3(-0.38, 0.07, 0.36), Vector3(0.46, 0.07, 0.02), 0.065],
			[Vector3(-0.44, 0.20, 0.24), Vector3(0.36, 0.19, 0.10), 0.07], [Vector3(-0.20, 0.30, -0.02), Vector3(0.44, 0.27, 0.26), 0.055]]:
		var middle: Vector3 = (b[0] + b[1]) * 0.5 + Vector3(0, 0.035, 0.03)
		m.tube([b[0], middle, b[1]], [b[2] * 0.75, b[2], b[2] * 0.6], m.vary(Color("cbb998"), 0.05), 7, 6)
	m.tube([Vector3(0.05, 0.24, 0.17), Vector3(0.20, 0.46, 0.06)], [0.04, 0.015], Color("bfae90"), 5, 2)
	return m


## Short green stubble in a low tussock.
static func _fibre_stem() -> MeshKit:
	var m := MeshKit.new(73)
	m.ball(Vector3(0, -0.01, 0), Vector3(0.30, 0.07, 0.27), Color("7d6a45"), 10, 4, 0.06)
	m.tuft(Vector3(0, 0.03, 0), 18, 0.20, Color("6f8a45"), Color("a9b466"), 0.035, 0.75)
	return m


## Tall and golden, like the sheaves lying loose.
static func _fibre_gift() -> MeshKit:
	var m := MeshKit.new(74)
	for p: Vector3 in [Vector3(0, 0.02, 0), Vector3(0.14, 0.02, 0.08), Vector3(-0.12, 0.02, 0.10)]:
		m.tuft(p, 13, 0.78 if p.x == 0.0 else 0.62, Color("c99a3c"), Color("ffe9a0"), 0.045, 0.5)
	return m


## A line of weed and chips where the tide turns.
static func _shells_stem() -> MeshKit:
	var m := MeshKit.new(75)
	m.stuff = "sand"
	m.ball(Vector3(0, -0.02, 0), Vector3(0.56, 0.09, 0.38), Color("e2c795"), 12, 4, 0.05)
	m.stuff = "leaf"
	m.tube([Vector3(-0.62, 0.03, 0.18), Vector3(-0.25, 0.08, 0.34), Vector3(0.20, 0.06, 0.36), Vector3(0.60, 0.03, 0.20)], [0.03, 0.05, 0.045, 0.02], Color("6d6a3c"), 5, 7)
	m.stuff = ""
	return m


## Cockles and scallops in a heap, ribbed side up.
static func _shells_gift() -> MeshKit:
	var m := MeshKit.new(76)
	m.stuff = "spiral_shell"
	var tones := ["f2b39a", "fff4e4", "dd8f7c", "f3cf9a", "e9a6a0"]
	for i in 11:
		var a := i * 2.4
		var out := 0.07 * sqrt(i * 3.4)
		_cockle(m, Vector3(cos(a) * out * 1.2, 0.25 - out * 0.52, sin(a) * out * 0.85), 0.13 + 0.03 * (i % 3), Vector3(sin(a) * 0.5, a * 1.7, -cos(a) * 0.5), Color(tones[i % 5]))
	m.stuff = ""
	return m


static func _cockle(m: MeshKit, at: Vector3, size: float, turn: Vector3, color: Color) -> void:
	var b := Basis.from_euler(turn)
	m.surf(10, 3, func(u: float, v: float) -> Vector3:
		var a := lerpf(-1.25, 1.25, u)
		var out := size * 1.5 * v * (1.0 + 0.05 * cos(u * 10.0 * PI))
		return at + b * Vector3(sin(a) * out * 0.75, size * 0.62 * sin(minf(1.0, v * 1.15 + 0.1) * PI) * cos(a * 0.8) + 0.02, cos(a) * out - size * 0.7),
		func(u: float, v: float, _p: Vector3) -> Color: return color.lerp(Color("fffaf0"), 0.35 * float(int(u * 10.0) % 2) + 0.3 * (1.0 - v)), false, true)


## A low bank with a wet, dug face.
static func _clay_stem() -> MeshKit:
	var m := MeshKit.new(77)
	m.stuff = "wet_sand"
	m.ball(Vector3(0, -0.04, -0.16), Vector3(0.66, 0.36, 0.40), Color("8f4f3a"), 12, 5, 0.06)
	m.ball(Vector3(0.05, -0.02, 0.20), Vector3(0.52, 0.07, 0.30), Color("a85f45"), 10, 3, 0.05)
	m.stuff = "moss"
	m.ball(Vector3(-0.04, 0.26, -0.26), Vector3(0.50, 0.09, 0.27), Color("6f9a52"), 10, 3, 0.05)
	m.stuff = ""
	return m


## Lumps cut out of it, smooth as butter.
static func _clay_gift() -> MeshKit:
	var m := MeshKit.new(78)
	m.stuff = "smooth"
	for p: Array in [[Vector3(-0.24, 0.12, 0.24), 0.3, 0.17], [Vector3(0.12, 0.12, 0.30), -0.4, 0.18], [Vector3(-0.05, 0.31, 0.22), 0.9, 0.15], [Vector3(0.40, 0.11, 0.16), 0.2, 0.13]]:
		m.ball(p[0], Vector3(1.25, 0.78, 0.95) * float(p[2]), m.vary(Color("d9805c"), 0.05), 9, 6, 0.03)
	m.stuff = ""
	return m


## A hollow among round stones, where the sea sorts what it carries.
static func _glass_stem() -> MeshKit:
	var m := MeshKit.new(79)
	m.stuff = "stone"
	for i in 7:
		var a := i * TAU / 7.0 + 0.3
		var size := 0.13 + 0.035 * (i * 5 % 3)
		m.ball(Vector3(cos(a) * 0.50, size * 0.35, sin(a) * 0.36), Vector3(size * 1.2, size * 0.8, size), m.vary(Color("9b958c"), 0.06), 8, 5, 0.03)
	m.stuff = ""
	return m


## Worn pieces of every colour that bottles come in.
static func _glass_gift() -> MeshKit:
	var m := MeshKit.new(80)
	m.stuff = "smooth"
	m.glow = 0.25
	var tones := ["5fc2b4", "9fdcae", "e6f5ea", "4f9fc4", "f0b95a"]
	for i in 13:
		var a := i * 2.4
		var out := 0.095 * sqrt(float(i))
		m.ball(Vector3(cos(a) * out * 1.15, 0.24 - out * 0.52, sin(a) * out * 0.8), Vector3(0.115, 0.06 + 0.02 * (i % 2), 0.085), Color(tones[i % 5]), 7, 4, 0.02)
	m.glow = 0.0
	m.stuff = ""
	return m


## A rock with one sheet still wedged under it.
static func _copper_stem() -> MeshKit:
	var m := MeshKit.new(81)
	m.stuff = "rock"
	m.ball(Vector3(-0.12, 0.10, -0.22), Vector3(0.48, 0.34, 0.32), Color("8d8378"), 10, 6, 0.08)
	_sheet(m, Vector3(0.36, 0.10, -0.24), Vector2(0.44, 0.34), Vector3(0.3, 0.5, 0.25), Color("4f8f83"))
	return m


## Sheets gone green, one rolled up by the waves, bright where they rub.
static func _copper_gift() -> MeshKit:
	var m := MeshKit.new(82)
	_sheet(m, Vector3(-0.10, 0.07, 0.24), Vector2(0.66, 0.42), Vector3(0.05, 0.25, 0.04), Color("63ad9c"))
	_sheet(m, Vector3(0.10, 0.15, 0.20), Vector2(0.54, 0.38), Vector3(-0.06, -0.35, 0.06), Color("7fc4ae"))
	_sheet(m, Vector3(0.10, 0.38, 0.02), Vector2(0.44, 0.48), Vector3(1.05, 0.15, 0.05), Color("5aa090"))
	m.stuff = "brass"
	m.tube([Vector3(-0.38, 0.17, 0.12), Vector3(0.14, 0.22, 0.34)], [0.065, 0.065], Color("cf8250"), 8, 1)
	m.stuff = ""
	return m


## A thin plate with a wave in it and a worn edge.
static func _sheet(m: MeshKit, at: Vector3, size: Vector2, turn: Vector3, color: Color) -> void:
	var b := Basis.from_euler(turn)
	m.stuff = "brass"
	for top: bool in [true, false]:
		m.surf(6, 2, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) if top else (0.5 - u)
			return at + b * Vector3(x * size.x, 0.035 * sin(x * 7.0) + (0.012 if top else -0.012), (v - 0.5) * size.y),
			func(u: float, v: float, _p: Vector3) -> Color: return color.lerp(Color("d58a58"), 0.75 * smoothstep(0.38, 0.5, maxf(absf(u - 0.5), absf(v - 0.5)))), false, false)
	m.stuff = ""


## Cut ends standing in mud.
static func _reeds_stem() -> MeshKit:
	var m := MeshKit.new(83)
	m.stuff = "wet_sand"
	m.ball(Vector3(0, -0.03, 0), Vector3(0.44, 0.08, 0.32), Color("7a6248"), 10, 3, 0.05)
	m.stuff = ""
	for i in 9:
		var a := i * 2.4
		var at := Vector3(cos(a), 0, sin(a) * 0.72) * 0.11 * sqrt(float(i))
		m.stick(at, at + Vector3(0.01, 0.13 + 0.02 * (i % 3), 0), 0.014, Color("8fa35c"), 4)
	return m


## Tall and straight, with brown heads that lean with the wind.
static func _reeds_gift() -> MeshKit:
	var m := MeshKit.new(84)
	for i in 9:
		var a := i * 2.4
		var at := Vector3(cos(a), 0, sin(a) * 0.72) * 0.11 * sqrt(float(i)) + Vector3(0, 0.10, 0)
		var to := at + Vector3(cos(a) * 0.09, 0.78 + 0.07 * (i * 5 % 4), sin(a) * 0.09)
		m.tube([at, to], [0.014, 0.009], m.vary(Color("8aa65a"), 0.05), 4, 1)
		if i % 3 != 2:
			m.tube([to - (to - at) * 0.20, to - (to - at) * 0.16, to - (to - at) * 0.03, to], [0.012, 0.032, 0.030, 0.010], Color("7d4f32"), 6, 3)
	m.tuft(Vector3(0, 0.06, 0), 9, 0.62, Color("6f9048"), Color("bccb7c"), 0.032, 0.30)
	return m


## A hollow log on its side. The bees that lived in it have found a larger one.
static func _wax_stem() -> MeshKit:
	var m := MeshKit.new(85)
	m.stuff = "wood"
	m.tube([Vector3(-0.52, 0.19, -0.18), Vector3(0.0, 0.22, -0.20), Vector3(0.46, 0.19, -0.14)], [0.17, 0.21, 0.18], Color("94765a"), 11, 6)
	m.tube([Vector3(0.10, 0.32, -0.22), Vector3(0.20, 0.50, -0.30)], [0.07, 0.035], Color("94765a"), 7, 2)
	m.stuff = ""
	m.ball(Vector3(-0.05, 0.25, 0.005), Vector3(0.22, 0.12, 0.022), Color("33241f"), 12, 5)
	m.stuff = "moss"
	m.ball(Vector3(0.24, 0.35, -0.16), Vector3(0.20, 0.05, 0.12), Color("7a9c55"), 9, 3, 0.05)
	m.stuff = ""
	return m


## Slabs of old comb leaning on it, the colour of toffee.
static func _wax_gift() -> MeshKit:
	var m := MeshKit.new(86)
	m.stuff = "smooth"
	for each: Array in [[Vector3(-0.26, 0.17, 0.16), Vector3(-0.35, 0.25, 0.10), 0.185], [Vector3(0.05, 0.19, 0.22), Vector3(-0.45, -0.15, -0.08), 0.205], [Vector3(0.32, 0.13, 0.20), Vector3(-0.60, 0.50, 0.0), 0.150]]:
		_comb(m, each[0], each[1], each[2])
	m.stuff = ""
	return m


## A rock the tide goes over, rough with barnacles.
static func _mussels_stem() -> MeshKit:
	var m := MeshKit.new(98)
	m.stuff = "rock"
	m.ball(Vector3(-0.02, 0.07, -0.04), Vector3(0.50, 0.24, 0.36), Color("6f6d68"), 12, 6, 0.08)
	m.ball(Vector3(0.34, 0.03, 0.14), Vector3(0.20, 0.12, 0.18), Color("7d7a72"), 9, 4, 0.08)
	m.stuff = ""
	for i in 9:
		var a := 0.9 * i + 2.2
		m.ball(Vector3(cos(a) * 0.40, 0.14 + 0.03 * (i % 3), sin(a) * 0.27 - 0.06), Vector3(0.030, 0.026, 0.030), Color("e4ddcc"), 6, 3)
	return m


## A clump of them, sharp end down, as they hold on to each other.
static func _mussels_gift() -> MeshKit:
	var m := MeshKit.new(99)
	m.stuff = "smooth"
	for i in 20:
		var a := i * 2.4
		var out := 0.072 * sqrt(float(i))
		var at := Vector3(cos(a) * out * 1.15, 0.35 - out * 0.50, sin(a) * out * 0.85 + 0.05)
		mussel(m, Transform3D(Basis.from_euler(Vector3(0.9 * sin(a) * out / 0.24, a * 1.3, -0.9 * cos(a) * out / 0.24)), at), 0.145 + 0.016 * (i % 3), m.vary(Color("2f3b58"), 0.05))
	m.stuff = ""
	return m


## One of them, standing on its sharp end, `high` tall.
static func mussel(m: MeshKit, at: Transform3D, high: float, color: Color) -> void:
	m.surf(8, 5, func(u: float, v: float) -> Vector3:
		var r := pow(sin(PI * pow(v, 0.72)), 0.8) * high
		return at * Vector3(cos(u * TAU) * r * 0.42, (v - 0.35) * high * 1.5, sin(u * TAU) * r * 0.27),
		func(_u: float, v: float, _p: Vector3) -> Color: return color.lerp(Color("7f86a8"), 0.45 * (1.0 - v)), true)


## A flat rock at the edge of the water, with the stumps of what was cut.
static func _seaweed_stem() -> MeshKit:
	var m := MeshKit.new(100)
	m.stuff = "rock"
	m.ball(Vector3(0.0, 0.04, -0.02), Vector3(0.48, 0.17, 0.36), Color("77736b"), 12, 5, 0.08)
	m.stuff = "leaf"
	for i in 7:
		var a := i * 2.4
		var at := Vector3(cos(a), 0, sin(a) * 0.75) * 0.10 * sqrt(float(i)) + Vector3(0, 0.17, 0)
		m.stick(at, at + Vector3(0.01, 0.06, 0), 0.014, Color("5d5a2c"), 4)
	m.stuff = ""
	return m


## Long wet ribbons of it, lying over the rock and down its sides.
static func _seaweed_gift() -> MeshKit:
	var m := MeshKit.new(101)
	m.stuff = "leaf"
	for i in 15:
		var a := i * TAU / 15.0 + 0.3 * sin(i * 3.0)
		var long := 0.50 + 0.07 * (i % 3)
		var side := Vector3(-sin(a), 0, cos(a)) * (0.058 + 0.014 * (i % 2))
		var out := Vector3(cos(a), 0, sin(a) * 0.78)
		var tone := m.vary([Color("7c7a2e"), Color("5f6b2c"), Color("94803a")][i % 3], 0.05)
		m.surf(2, 7, func(u: float, v: float) -> Vector3:
			var wave := 0.020 * sin(v * 15.0 + i * 1.7)
			return out * long * v + side * (u - 0.5) * 2.0 * sin(PI * clampf(v * 0.88 + 0.10, 0.0, 1.0)) + Vector3(0, 0.215 + 0.07 * sin(PI * minf(1.0, v * 1.5)) * (1.0 - v) - 0.20 * v * v + wave * (2.0 * u - 1.0) + 0.01 * (i % 4), 0),
			func(u: float, v: float, _p: Vector3) -> Color: return tone.lightened(0.16 * v + 0.10 * absf(u - 0.5)), false, true)
	m.stuff = ""
	return m


## Never lies ashore.
static func _pot_fish_stem() -> MeshKit:
	return MeshKit.new(102)


## A fish rolled in a broad leaf and tied, with its tail out at one end.
static func _pot_fish_gift() -> MeshKit:
	var m := MeshKit.new(103)
	m.stuff = "leaf"
	var green := Color("5f9a50")
	m.surf(14, 9, func(u: float, v: float) -> Vector3:
		var r := 0.085 * pow(sin(PI * clampf(v * 0.90 + 0.05, 0.0, 1.0)), 0.55)
		return Vector3((v - 0.5) * 0.50, 0.085 + sin(u * TAU) * r, cos(u * TAU) * r * 1.15),
		func(u: float, _v: float, _p: Vector3) -> Color: return green.lightened(0.16 * float(roundi(u * 14.0) % 2)), true)
	m.stuff = "smooth"
	for side: float in [-1.0, 1.0]:
		m.tube([Vector3(0.20, 0.085, 0), Vector3(0.28, 0.090 + 0.022 * side, 0), Vector3(0.35, 0.090 + 0.075 * side, 0)], [0.026, 0.022, 0.006], Color("aebfc4"), 6, 4)
	m.stuff = ""
	for x: float in [-0.10, 0.09]:
		var ring := []
		for i in 13:
			var a := i * TAU / 12.0
			ring.append(Vector3(x, 0.085 + sin(a) * 0.088, cos(a) * 0.101))
		m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.007), Color("e2cfa4"), 5, 12)
	return m


## Never lies ashore, so nothing stands where it was.
static func _salt_stem() -> MeshKit:
	return MeshKit.new(96)


## A handful of it in a teal saucer.
static func _salt_gift() -> MeshKit:
	var m := MeshKit.new(97)
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.115], [0.018, 0.125], [0.050, 0.225], [0.066, 0.232], [0.072, 0.220], [0.050, 0.185], [0.040, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
		return Pottery.CLAY if v < 0.30 else (HomeKit.CREAM if v > 0.52 and v < 0.75 else HomeKit.SEA), 28)
	m.stuff = "sand"
	var white := Color("fffaf0")
	m.surf(22, 7, func(u: float, v: float) -> Vector3:
		var out := 0.190 * (1.0 - v) * (1.0 + 0.05 * sin(u * TAU * 3.0))
		return Vector3(cos(u * TAU) * out, 0.052 + 0.135 * pow(v, 0.8) + 0.007 * sin(u * 37.0 + v * 11.0), sin(u * TAU) * out),
		func(u: float, v: float, _p: Vector3) -> Color: return white.darkened(0.10 * (1.0 - v) + 0.05 * float((roundi(u * 22.0) + roundi(v * 7.0)) % 2)), true)
	for i in 14:
		var a := i * 2.4
		var r := 0.165 * sqrt((i + 0.5) / 14.0)
		m.box(Vector3(cos(a) * r, 0.062 + 0.135 * pow(1.0 - r / 0.190, 0.8), sin(a) * r), Vector3.ONE * (0.026 + 0.008 * (i % 3)), [white, Color("dfeae9"), Color("ffffff")][i % 3], Vector3(0.5 * i, 0.9 * i, 0.3 * i), 0.003)
	m.stuff = ""
	return m


## Cells pressed in both faces of a round slab.
static func _comb(m: MeshKit, at: Vector3, turn: Vector3, wide: float) -> void:
	var b := Basis.from_euler(turn)
	var wax := Color("e6a93c")
	m.surf(18, 5, func(u: float, v: float) -> Vector3:
		var k := roundi(v * 5)
		var out: float = [0.0, 0.88, 1.0, 1.0, 0.88, 0.0][k] * wide * (1.0 + 0.05 * sin(u * TAU * 3.0))
		return at + b * Vector3(cos(u * TAU) * out, sin(u * TAU) * out, [0.036, 0.036, 0.022, -0.022, -0.036, -0.036][k]), wax, true)
	for y in range(-2, 3):
		for x in range(-2, 3):
			var p := Vector2((x + 0.5 * absf(float(y % 2))) * 0.40, y * 0.36) * wide
			if p.length() < wide * 0.84:
				m.ball(at + b * Vector3(p.x, p.y, 0.036), b.get_scale() * Vector3(0.15, 0.15, 0.03) * wide, Color("a9671f"), 6, 3)


## A shelf of it breaking out of the slope.
static func _sandstone_stem() -> MeshKit:
	var m := MeshKit.new(87)
	m.stuff = "rock"
	m.ball(Vector3(-0.04, 0.06, -0.24), Vector3(0.62, 0.17, 0.30), Color("cf955c"), 12, 5, 0.06)
	m.ball(Vector3(0.05, 0.22, -0.28), Vector3(0.48, 0.12, 0.25), Color("e6ba80"), 11, 5, 0.06)
	m.stuff = "sand"
	m.ball(Vector3(0.0, -0.03, 0.16), Vector3(0.60, 0.07, 0.36), Color("eacf9c"), 11, 3, 0.05)
	m.stuff = ""
	return m


## Blocks that have split off along their layers.
static func _sandstone_gift() -> MeshKit:
	var m := MeshKit.new(88)
	m.stuff = "rock"
	for each: Array in [[Vector3(-0.27, 0.11, 0.18), Vector3(0.34, 0.20, 0.26), 0.3], [Vector3(0.16, 0.12, 0.24), Vector3(0.38, 0.22, 0.27), -0.25], [Vector3(-0.05, 0.32, 0.14), Vector3(0.36, 0.17, 0.25), 0.12]]:
		var turn := Vector3(0, each[2], 0)
		var size: Vector3 = each[1]
		for i in 3:
			m.box(each[0] + Vector3(0, (i - 1) * size.y / 3.0, 0), Vector3(size.x - 0.015 * (i % 2), size.y / 3.0, size.z - 0.015 * (i % 2)), [Color("dc9a5a"), Color("f0cf98"), Color("cb8350")][(i + int(size.x * 100.0)) % 3], turn, 0.012)
	m.stuff = ""
	return m


## The foot of a paperbark, white and flaking.
static func _bark_stem() -> MeshKit:
	var m := MeshKit.new(89)
	m.stuff = "wood"
	m.tube([Vector3(-0.02, -0.03, -0.24), Vector3(-0.03, 0.26, -0.24), Vector3(0.0, 0.60, -0.26)], [0.25, 0.20, 0.17], Color("d8c4ac"), 11, 6)
	m.ball(Vector3(0.0, 0.60, -0.26), Vector3(0.168, 0.03, 0.168), Color("b58a68"), 11, 4)
	for side: float in [-1.0, 1.0]:
		m.tube([Vector3(side * 0.10, 0.16, -0.20), Vector3(side * 0.30, 0.05, -0.10), Vector3(side * 0.48, -0.02, -0.02)], [0.09, 0.06, 0.02], Color("cbb59b"), 7, 4)
	m.stuff = ""
	return m


## Sheets of it, some rolled up as they fell.
static func _bark_gift() -> MeshKit:
	var m := MeshKit.new(90)
	m.stuff = "wood"
	for each: Array in [[Vector3(-0.24, 0.09, 0.20), 0.35, 0.095, 0.50], [Vector3(0.18, 0.09, 0.26), -0.25, 0.090, 0.46], [Vector3(-0.02, 0.23, 0.22), 0.08, 0.080, 0.44]]:
		var b := Basis(Vector3.UP, each[1])
		var wide: float = each[2]
		var long: float = each[3]
		m.surf(6, 14, func(u: float, v: float) -> Vector3:  # Rolled a turn and a half.
			var a := v * TAU * 1.5
			var out := wide * lerpf(1.0, 0.42, v)
			return each[0] + b * Vector3((u - 0.5) * long, cos(a) * out, sin(a) * out),
			func(u: float, v: float, _p: Vector3) -> Color: return Color("f0e2cd") if roundi(v * 14.0 + u * 6.0) % 3 else Color("c99f82"))
	m.stuff = ""
	return m


## Down in the long grass, where the wind has dropped it.
static func _copper_crab_stem() -> MeshKit:
	return _fibre_stem()


## The vane for a cottage's roof (BuildModels.vane), with its rod stuck in the ground.
static func _copper_crab_gift() -> MeshKit:
	var m := MeshKit.new(94)
	m.xf = Transform3D(Basis(Vector3.UP, 0.30) * Basis(Vector3.BACK, 0.24), Vector3(0.0, 0.14, 0.30))
	BuildModels._draw_vane(m)
	return m


## Among the driftwood, against the same old root.
static func _ship_wheel_stem() -> MeshKit:
	return _driftwood_stem()


## A ship's wheel, as it leans where the sea has put it down.
static func _ship_wheel_gift() -> MeshKit:
	var m := MeshKit.new(93)
	FurnitureModels.SETS.yard.ship_wheel(m, Transform3D(Basis(Vector3.UP, -0.15) * Basis(Vector3.RIGHT, -0.32), Vector3(0.0, 0.50, 0.12)), 0.40)
	return m


static func _ship_window_stem() -> MeshKit:
	return MeshKit.new(94)


## A round window off a ship, leaning in the old boat with the light in it.
static func _ship_window_gift() -> MeshKit:
	var m := MeshKit.new(95)
	FurnitureModels.SETS.glass.round_window(m, Transform3D(Basis(Vector3.UP, -0.95) * Basis(Vector3.RIGHT, -0.38), Vector3(0.0, 0.40, 0.08)), 0.34)
	return m
