class_name PackModels
extends RefCounted
## What somebody carries on their back (core/carry.gd): a small backpack of woven grass, a tall one on a frame with a bed
## roll on top, the same with a bag on each side, and a taller frame with a basket over all of it. Drawn where it sits on a person who stands still, and larger by itself for the button in the corner.

const AT := Vector3(0, 0.74, -0.19)  ## Where it hangs from the back. It goes from here when they sit down.
const HAIR_UP := {"long": 0.48, "headscarf": 0.58, "ponytail": 0.78}  ## Hair that would hang into one is gathered up, to this part of its length.
const CANVAS := Color("c98d4f")
const LEATHER := Color("7a4a30")
const FRAME := Color("7a5236")
const REED := Color("dcb765")
const CORAL := Color("d9694a")
const BRASS := Color("f3d078")
const WOOD := Color("b99a74")
const SIDES := Color("3f8790")
const ROPE := Color("e0c48c")
const ON_FRAME: Array[String] = ["framed_pack", "side_pack", "tall_pack"]

static var _made := {}


## On a person, for the joint "back" in PersonModel. A pack this build doesn't know is drawn as the first.
static func worn(id: String) -> Mesh:
	return _keep(id, func(m: MeshKit) -> void:
		_body(m, id)
		_straps(m, 0.84 if id in ON_FRAME else 0.86))


## By itself, from behind, for the button and the tray. `full` is what Carry.looks() says.
static func shown(id: String, full := 0) -> Mesh:
	return _keep("%s_%d" % [id, full], func(m: MeshKit) -> void:
		var tall := id in ON_FRAME
		var size: float = {"framed_pack": 1.22, "side_pack": 1.10, "tall_pack": 0.94}.get(id, 1.75)
		m.xf = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * size), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, -0.44 if tall else -0.50, 0.28))
		_body(m, id)
		var top: float = {"framed_pack": 0.95, "side_pack": 0.95, "tall_pack": 1.22}.get(id, 0.86)
		var wide := 1.0 if tall else 0.72
		m.stuff = "wood"
		for i: int in [0, 2, 4][full]:  # What sticks out of it.
			var x := (-0.15 + i * 0.095) * wide
			var end := Vector3(x * 1.5, top + 0.20 + 0.03 * (i * 3 % 4), -0.17)
			m.stick(Vector3(x, top - 0.10, -0.24), end, 0.030, m.vary(WOOD, 0.10), 7)
			m.ball(end, 0.030, Color("ecd6ae"), 7, 4)
		if full == 2:
			m.stuff = "straw"
			for k in 4:
				m.tube([Vector3(0.17 * wide, top - 0.08, -0.24), Vector3((0.21 + k * 0.012) * wide, top + 0.12, -0.24), Vector3((0.22 + k * 0.035) * wide, top + 0.26 - 0.02 * k, -0.22)], [0.016, 0.014, 0.006], m.vary(REED, 0.08), 5, 5)
		m.stuff = "")


static func _body(m: MeshKit, id: String) -> void:
	match id:
		"framed_pack": _framed(m)
		"side_pack":
			_framed(m)
			_side_bags(m)
		"tall_pack":
			_frame(m, 1.16)
			_sack(m, 0.665, Vector3(0.195, 0.215, 0.135))
			_side_bags(m)
			_basket(m, 0.93)
		_: _backpack(m)


static func _keep(key: String, draw: Callable) -> Mesh:
	if not _made.has(key):
		var m := MeshKit.new(3)
		draw.call(m)
		_made[key] = m.mesh()
	return _made[key]


## The sack, its flap and its pocket. `y` is its middle, and `half` how far it goes from there: across, up and back.
static func _sack(m: MeshKit, y: float, half: Vector3) -> void:
	var back := -0.20 - half.z * 0.62
	m.stuff = "cloth"
	m.ball(Vector3(0, y, back), half, CANVAS, 16, 10, 0.02)
	m.ball(Vector3(0, y + half.y * 0.60, back - 0.004), Vector3(half.x * 1.05, half.y * 0.44, half.z * 1.10), CANVAS.darkened(0.16), 16, 8, 0.02)
	m.ball(Vector3(0, y - half.y * 0.32, back - half.z * 0.80), Vector3(half.x * 0.60, half.y * 0.40, half.z * 0.42), CANVAS.lightened(0.12), 12, 7, 0.02)
	m.stuff = "smooth"
	for s: float in [-1.0, 1.0]:  # Two straps over the flap, each with a buckle.
		var x := s * half.x * 0.56
		m.tube([Vector3(x, y + half.y * 0.98, back - half.z * 0.30), Vector3(x, y + half.y * 0.66, back - half.z * 0.98), Vector3(x, y + half.y * 0.20, back - half.z * 1.06), Vector3(x, y - half.y * 0.08, back - half.z * 0.92)],
				[0.014, 0.014, 0.014, 0.012], LEATHER, 5, 7)
		m.ball(Vector3(x, y + half.y * 0.12, back - half.z * 1.08), Vector3(0.022, 0.022, 0.012), BRASS, 7, 4)
	m.stuff = ""


## Over the shoulders and back under the arms, a little off any coat.
static func _straps(m: MeshKit, top: float) -> void:
	m.stuff = "smooth"
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.10, top, -0.20), Vector3(s * 0.128, 0.965, -0.10), Vector3(s * 0.135, 0.985, 0.03), Vector3(s * 0.138, 0.90, 0.132), Vector3(s * 0.158, 0.76, 0.160), Vector3(s * 0.225, 0.65, 0.140), Vector3(s * 0.285, 0.60, 0.02), Vector3(s * 0.235, 0.61, -0.155), Vector3(s * 0.12, 0.62, -0.25)],
				[0.020, 0.022, 0.022, 0.022, 0.022, 0.018, 0.016, 0.016, 0.016], LEATHER, 5, 18)
	m.stuff = ""


static func _backpack(m: MeshKit) -> void:
	_sack(m, 0.70, Vector3(0.175, 0.185, 0.125))
	m.stuff = "smooth"
	m.tube([Vector3(-0.045, 0.875, -0.26), Vector3(-0.035, 0.925, -0.27), Vector3(0.035, 0.925, -0.27), Vector3(0.045, 0.875, -0.26)], [0.011, 0.012, 0.012, 0.011], LEATHER, 5, 8)
	m.stuff = ""


## Two poles and what holds them apart.
static func _frame(m: MeshKit, high: float) -> void:
	var lean := func(y: float) -> float: return -0.235 - (y - 0.41) * 0.091
	m.stuff = "wood"
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.215, 0.41, lean.call(0.41)), Vector3(s * 0.215, high, lean.call(high)), 0.018, FRAME, 7)
	for y: float in [0.46, high - 0.06] + ([0.90] if high > 1.0 else []):
		m.stick(Vector3(-0.255, y, lean.call(y)), Vector3(0.255, y, lean.call(y)), 0.015, FRAME, 7)


## A round bag of woven cloth tied to either side with rope, and a coil of it over the left one.
static func _side_bags(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * 0.265, 0.60, -0.300)
		m.stuff = "cloth"
		m.ball(at, Vector3(0.085, 0.145, 0.105), SIDES, 12, 9, 0.02)
		m.ball(at + Vector3(0, 0.145, 0), Vector3(0.050, 0.032, 0.058), SIDES.lightened(0.16), 9, 5, 0.02)
		m.stuff = "straw"
		for y: float in [0.095, -0.03]:
			var wide := sqrt(maxf(0.0, 1.0 - pow(y / 0.145, 2.0))) * 1.04
			m.tube(range(13).map(func(i: int) -> Vector3: return at + Vector3(cos(TAU * i / 12.0) * 0.085 * wide, y, sin(TAU * i / 12.0) * 0.105 * wide)), range(13).map(func(_i: int) -> float: return 0.009), ROPE, 5, 24)
	m.stuff = ""


## An open basket on top of the frame, with a rolled cloth lying in it.
static func _basket(m: MeshKit, foot: float) -> void:
	var back := -0.400
	m.stuff = "straw"
	for i in 5:
		var k := i / 4.0
		var wide := 0.185 + 0.035 * k
		m.tube(range(17).map(func(j: int) -> Vector3: return Vector3(cos(TAU * j / 16.0) * wide, foot + 0.025 + 0.045 * i, back + sin(TAU * j / 16.0) * wide * 0.66)), range(17).map(func(_j: int) -> float: return 0.026), m.vary(REED, 0.06) if i < 4 else REED.darkened(0.18), 6, 32)
	m.ball(Vector3(0, foot + 0.02, back), Vector3(0.185, 0.030, 0.122), REED.darkened(0.15), 12, 5)
	m.stuff = "cloth"
	var roll := Vector3(0, foot + 0.215, back)
	m.tube([roll - Vector3(0.175, 0, 0), roll - Vector3(0.17, 0, 0), roll, roll + Vector3(0.17, 0, 0), roll + Vector3(0.175, 0, 0)], [0.02, 0.066, 0.070, 0.066, 0.02], CORAL, 11, 6)
	m.stuff = ""


static func _framed(m: MeshKit) -> void:
	_frame(m, 0.96)
	_sack(m, 0.665, Vector3(0.195, 0.215, 0.135))
	m.stuff = "straw"  # The bed roll, tied on with two bands.
	var roll := Vector3(0, 0.935, -0.425)
	m.tube([roll - Vector3(0.275, 0, 0), roll - Vector3(0.27, 0, 0), roll, roll + Vector3(0.27, 0, 0), roll + Vector3(0.275, 0, 0)], [0.02, 0.070, 0.074, 0.070, 0.02], REED, 11, 6)
	m.stuff = "cloth"
	for x: float in [-0.15, 0.15]:
		m.tube([roll + Vector3(x - 0.018, 0, 0), roll + Vector3(x - 0.014, 0, 0), roll + Vector3(x + 0.014, 0, 0), roll + Vector3(x + 0.018, 0, 0)], [0.03, 0.082, 0.082, 0.03], CORAL, 11, 3)
	m.stuff = ""


## Everything a build needs an improved copy of. For tests/collect.gd.
static func make_all() -> void:
	for id: String in Carry.PACKS:
		worn(id)
		for full in 3:
			shown(id, full)
