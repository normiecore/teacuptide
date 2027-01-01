extends RefCounted
## What stands about in the fourth part of the main story: a round door under the hill with plates beside it, a lid, a wall that
## crumbles, small holes, and what is packed. See look/models/story/story_things.gd, which asks here for what it doesn't know.

const Burrow := preload("res://look/models/burrow_models.gd")

const DOOR := 0.72  ## The round door, from its middle to its frame,
const DOOR_UP := 0.66  ## and how high that middle is.
const GREY := Color("8f979c")
const PALE := Color("dfe2df")
const PLATE := Color("8a5a3c")
const BRICK := Color("b9674a")
const TOWEL := Color("f1ead9")
const WICKER := Color("b98a4e")


## Returns whether it is one of these.
static func draw(m: MeshKit, what: String, _at: Transform3D, ground: Callable) -> bool:
	var number := int(what.get_slice("_", what.get_slice_count("_") - 1))
	match what.trim_suffix("_%d" % number):
		"round_door":  # And so many plates beside it.
			_round_door(m, number == 12)
			m.xf = m.xf * Transform3D(Basis.IDENTITY, Vector3(-1.10, ground.call(-1.10, 0.30), 0.30))
			_plates(m, mini(number, 11))
		"plates": _plates(m, number)
		"plate": _plate(m, Vector3(0, 0.02, 0))
		"plate_up": _plate(m, Vector3(0.0, 0.47, 0.12))  # On the table under the hill.
		"lid": _lid(m)
		"pot": _pot(m)
		"pot_plate":
			_pot(m)
			_plate(m, Vector3(0, 0.335, 0))
		"feather_button": _feather_button(m)
		"eighth_wall": _wall(m, number)
		"hole": _hole(m, ground)
		"filled": _filled(m, ground)
		"packed": _packed(m, number)
		_: return false
	return true


# --- Where Sid sleeps ---------------------------------------------------------------------------------------------------


## A round door in a hillock of its own, with a roll of turf over it that keeps the rain off. The hillock is behind it, towards -z.
static func _round_door(m: MeshKit, open: bool) -> void:
	var c := Vector3(0, DOOR_UP, 0)
	var low := -asin(clampf((DOOR_UP + 0.04) / DOOR, -1.0, 1.0))
	m.glow = Burrow.MATT
	m.stuff = "soil"
	m.surf(20, 1, func(u: float, v: float) -> Vector3:  # Behind the leaf it is dark and dry.
		return c + Vector3(cos(u * TAU) * DOOR * v, sin(u * TAU) * DOOR * v, -0.05), Color("3a241c"), true, false)
	m.stuff = "grass"
	m.surf(26, 9, func(u: float, v: float) -> Vector3:
		var a := lerpf(low - 0.04, PI - low + 0.04, u)
		var k := roundi(v * 9.0)
		var wave := 1.0 + 0.05 * sin(a * 5.0 + 1.0) + 0.02 * sin(a * 13.0)
		var out: float = DOOR + [0.03, 0.05, 0.13, 0.25, 0.38, 0.48, 0.47, 0.28, -0.15, -0.70][k] * wave
		var z: float = [-0.03, 0.10, 0.17, 0.10, -0.14, -0.55, -1.00, -1.38, -1.62, -1.70][k]
		return c + Vector3(cos(a) * out * (1.0 + 0.10 * smoothstep(2.0, 6.0, k)), sin(a) * out, z),
		func(u: float, v: float, _q: Vector3) -> Color: return Color("7a6a3a").lerp(Burrow.TURF.lerp(Burrow.TURF_DARK, 0.25 + 0.2 * sin(u * 21.0)), smoothstep(0.03, 0.3, v)), false, false)
	m.glow = 0.0
	m.stuff = ""
	for i in 26:
		var a := lerpf(0.05, PI - 0.05, (i + 0.5) / 26.0)
		var o := Vector3(cos(a), sin(a), 0)
		m.blade(c + o * (DOOR + 0.11 + 0.06 * absf(sin(i * 1.9))) + Vector3(0, 0, 0.13), o * 0.10 + Vector3(0, 0.05 - 0.09 * absf(sin(i * 3.1)), 0.07), 0.020, Burrow.TURF_DARK, m.vary(Color("ecd894"), 0.05), 0.3, 0.02)
	Burrow.ring(m, c + Vector3(0, 0, 0.03), Vector3.RIGHT, Vector2.ONE * (DOOR + 0.005), 0.050, Burrow.TIMBER.lightened(0.10), 26)
	var was := m.xf
	m.xf = was * (Transform3D(Basis(Vector3.UP, -1.9), Vector3(-DOOR * 0.95, 0.02, 0.06)) if open else Transform3D(Basis.IDENTITY, Vector3(-DOOR * 0.95, 0.02, 0.02)))
	Burrow.leaf(m, Vector2.ONE * DOOR * 0.95, DOOR_UP, Burrow.PAINT.lerp(GREY, 0.35))  # From the same pot of paint as the door of her own, nine winters ago.
	m.xf = was
	m.stuff = "stone"
	m.box(Vector3(0.02, 0.01, 0.20), Vector3(1.05, 0.06, 0.28), Color("c3b299"), Vector3(0, 0.03, 0.02), 0.012)  # The step nobody ever saw to.
	m.stuff = ""


static func _plates(m: MeshKit, many: int) -> void:
	for i in many:
		_plate(m, Vector3(0.012 * sin(i * 2.3), 0.02 + i * 0.036, 0.012 * cos(i * 1.7)))


## Brown, thrown by somebody with large thumbs.
static func _plate(m: MeshKit, at: Vector3) -> void:
	HomeKit.turned(m, at, [[0.0, 0.0], [0.0, 0.09], [0.026, 0.17], [0.038, 0.185], [0.040, 0.172], [0.014, 0.095], [0.012, 0.0]], m.vary(PLATE, 0.05), 18)


## The lid of a cooking pot, with its knob.
static func _lid(m: MeshKit) -> void:
	m.stuff = "iron"
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.21], [0.018, 0.215], [0.052, 0.15], [0.070, 0.05], [0.072, 0.0]], Color("59606a"), 20)
	m.stuff = ""
	m.ball(Vector3(0, 0.094, 0), Vector3(0.034, 0.028, 0.034), HomeKit.CORAL, 10, 7)


## The cooking pot as it hangs over a fire, set down on the ground on three short feet, and nothing on top.
static func _pot(m: MeshKit) -> void:
	var iron := Color("4b5560")
	m.stuff = "iron"
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		m.stick(Vector3(cos(a) * 0.14, 0.0, sin(a) * 0.14), Vector3(cos(a) * 0.11, 0.09, sin(a) * 0.11), 0.022, iron)
	HomeKit.turned(m, Vector3(0, 0.05, 0), [[0.0, 0.0], [0.01, 0.11], [0.05, 0.175], [0.11, 0.205], [0.17, 0.205], [0.22, 0.195], [0.25, 0.22], [0.265, 0.215], [0.25, 0.185], [0.16, 0.185], [0.08, 0.15], [0.05, 0.0]], iron, 22)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.20, 0.24, -0.06), Vector3(s * 0.265, 0.25, 0.0), Vector3(s * 0.20, 0.24, 0.06)], [0.013, 0.013, 0.013], iron, 5, 8)
	m.stuff = ""


static func _feather_button(m: MeshKit) -> void:
	var from := Vector3(-0.20, 0.02, 0.03)
	var to := Vector3(0.20, 0.05, -0.05)
	m.surf(12, 2, func(u: float, v: float) -> Vector3:
		var wide := 0.052 * pow(sin(clampf(u * 0.92 + 0.08, 0.0, 1.0) * PI), 0.6)
		return from.lerp(to, u) + Vector3(0.0, 0.012 * (1.0 - absf(v * 2.0 - 1.0)), (v * 2.0 - 1.0) * wide), func(u: float, _v: float, _q: Vector3) -> Color: return PALE.lerp(GREY, smoothstep(0.35, 0.8, u)))
	m.stick(from - Vector3(0.05, 0.008, -0.01), to, 0.005, PALE, 5)
	HomeKit.turned(m, Vector3(0.10, 0.012, 0.17), [[0.0, 0.0], [0.0, 0.045], [0.010, 0.05], [0.016, 0.04], [0.012, 0.0]], HomeKit.CORAL, 14)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(0.10 + s * 0.012, 0.025, 0.17), Vector3(0.006, 0.003, 0.006), Color("5b2a20"), 6, 3)


# --- The burrows --------------------------------------------------------------------------------------------------------


## Against a wall that is towards -z: loose earth, and brick by brick less of it.
static func _wall(m: MeshKit, done: int) -> void:
	const HIGH := 6
	var rows := [0, 2, 4, HIGH][clampi(done, 0, 3)] as int
	if rows < HIGH:
		m.glow = Burrow.MATT
		m.stuff = "soil"
		var k := 1.0 - 0.25 * done
		m.surf(16, 5, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var r := (1.0 - v) * (1.0 + 0.08 * sin(a * 4.0))
			return Vector3(cos(a) * r * 0.55, -0.02 + 0.42 * k * (1.0 - r * r), 0.12 + sin(a) * r * 0.30), Burrow.EARTH.darkened(0.12), true)
		m.glow = 0.0
		if done == 0:  # Somebody has tried to hold it up with what there was.
			m.stuff = "wood"
			for side: float in [-1.0, 1.0]:
				m.box(Vector3(side * 0.27, 0.40, 0.14), Vector3(0.10, 0.95, 0.045), HomeKit.PALE_WOOD, Vector3(-0.50, 0, side * 0.10), 0.008)
			m.box(Vector3(0.0, 0.60, 0.03), Vector3(0.96, 0.11, 0.045), HomeKit.PALE_WOOD.darkened(0.08), Vector3(-0.50, 0, 0.09), 0.008)
			m.stuff = ""
		for i in 5:
			m.ball(Vector3(-0.45 + i * 0.23, 0.04, 0.36 + 0.06 * sin(i * 2.1)), Vector3.ONE * (0.035 + 0.02 * absf(sin(i * 1.3))), m.vary(Burrow.DAMP, 0.08), 7, 5, 0.15)
	m.stuff = "stone"
	for row in rows:
		for i in 4 + row % 2:
			var x := (i - (3 + row % 2) * 0.5) * 0.26
			var half := 0.5 if row % 2 and i in [0, 4] else 1.0
			m.box(Vector3(x + (0.065 if half < 1.0 and i == 0 else -0.065 if half < 1.0 else 0.0), 0.07 + row * 0.135, -0.16), Vector3(0.24 * half, 0.115, 0.15), m.vary(BRICK, 0.09), Vector3(0, 0.02 * sin(row * 3.0 + i * 2.0), 0), 0.010)
	m.stuff = ""


# --- On the way -----------------------------------------------------------------------------------------------------------


static func _hole(m: MeshKit, ground: Callable) -> void:
	m.glow = Burrow.MATT
	m.stuff = "soil"
	m.surf(16, 3, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r: float = [0.24, 0.20, 0.12, 0.0][roundi(v * 3.0)]
		return Vector3(cos(a) * r, ground.call(cos(a) * r, sin(a) * r) + 0.012, sin(a) * r), func(_u: float, v: float, _q: Vector3) -> Color: return Color("8a5b3c").lerp(Color("3a241c"), smoothstep(0.1, 0.7, v)), true)
	m.surf(14, 5, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := 1.0 - v
		var x := 0.38 + cos(a) * r * 0.20
		var z := -0.10 + sin(a) * r * 0.17
		return Vector3(x, ground.call(x, z) - 0.02 + 0.17 * (1.0 - r * r), z), Color("a9784f"), true)
	m.glow = 0.0
	m.stuff = ""


static func _filled(m: MeshKit, ground: Callable) -> void:
	m.glow = Burrow.MATT
	m.stuff = "soil"
	m.surf(16, 4, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := 1.0 - v
		var x := cos(a) * r * 0.27
		var z := sin(a) * r * 0.25
		return Vector3(x, ground.call(x, z) - 0.008 + 0.045 * (1.0 - r * r * r), z), Color("a9784f"), true)
	m.glow = 0.0
	m.stuff = ""


# --- Packing ------------------------------------------------------------------------------------------------------------


## What people have brought to put things in, one more each time.
static func _packed(m: MeshKit, many: int) -> void:
	m.stuff = "wicker"
	HomeKit.turned(m, Vector3(0, 0, 0), [[0.01, 0.0], [0.01, 0.22], [0.26, 0.27], [0.27, 0.285], [0.265, 0.255], [0.04, 0.21], [0.04, 0.0]], WICKER, 18)
	m.stuff = ""
	if many > 0:
		m.stuff = "cloth"
		for i in 3:
			m.box(Vector3(0.0, 0.17 + i * 0.07, 0.0), Vector3(0.34 - i * 0.02, 0.06, 0.28), m.vary(TOWEL, 0.03), Vector3(0, 0.1 * i, 0), 0.02)
			m.box(Vector3(0.10, 0.17 + i * 0.07, 0.0), Vector3(0.03, 0.064, 0.285), HomeKit.SEA, Vector3(0, 0.1 * i, 0), 0.0)
		m.stuff = ""
	if many > 1:
		for at: Vector3 in [Vector3(0.42, 0.0, 0.12), Vector3(0.45, 0.17, 0.11)]:
			HomeKit.turned(m, at, [[0.0, 0.0], [0.0, 0.09], [0.15, 0.13], [0.16, 0.145], [0.19, 0.145], [0.19, 0.12], [0.03, 0.10], [0.03, 0.0]], m.vary(HomeKit.CLAY, 0.05), 14)
	if many > 2:
		m.stuff = "wood"
		m.box(Vector3(-0.44, 0.13, 0.05), Vector3(0.36, 0.26, 0.30), HomeKit.PALE_WOOD, Vector3(0, 0.18, 0), 0.01)
		m.stuff = ""
		HomeKit.binding(m, Vector3(-0.44, 0.27, 0.05), 0.07, 0.03, 2)
