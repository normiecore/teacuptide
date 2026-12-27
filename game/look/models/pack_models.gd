class_name PackModels
extends RefCounted
## What somebody carries on their back (core/carry.gd): a small backpack of woven grass, and a tall one on a frame with a bed
## roll on top. Drawn where it sits on a person who stands still, and larger by itself for the button in the corner.

const AT := Vector3(0, 0.74, -0.19)  ## Where it hangs from the back. It goes from here when they sit down.
const HAIR_UP := {"long": 0.48, "headscarf": 0.58, "ponytail": 0.78}  ## Hair that would hang into one is gathered up, to this part of its length.
const CANVAS := Color("c98d4f")
const LEATHER := Color("7a4a30")
const FRAME := Color("7a5236")
const REED := Color("dcb765")
const CORAL := Color("d9694a")
const BRASS := Color("f3d078")
const WOOD := Color("b99a74")

static var _made := {}


## On a person, for the joint "back" in PersonModel. A pack this build doesn't know is drawn as the first.
static func worn(id: String) -> Mesh:
	return _keep(id, func(m: MeshKit) -> void:
		if id == "framed_pack":
			_framed(m)
			_straps(m, 0.84)
		else:
			_backpack(m)
			_straps(m, 0.86))


## By itself, from behind, for the button and the tray. `full` is what Carry.looks() says.
static func shown(id: String, full := 0) -> Mesh:
	return _keep("%s_%d" % [id, full], func(m: MeshKit) -> void:
		var tall := id == "framed_pack"
		m.xf = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * (1.22 if tall else 1.75)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, -0.44 if tall else -0.50, 0.28))
		if tall:
			_framed(m)
		else:
			_backpack(m)
		var top := 0.95 if tall else 0.86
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


static func _framed(m: MeshKit) -> void:
	m.stuff = "wood"
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.215, 0.41, -0.235), Vector3(s * 0.215, 0.96, -0.285), 0.018, FRAME, 7)
	for at: Array in [[0.46, -0.240], [0.90, -0.281]]:
		m.stick(Vector3(-0.255, at[0], at[1]), Vector3(0.255, at[0], at[1]), 0.015, FRAME, 7)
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
