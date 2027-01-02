class_name LentCoat
extends RefCounted
## Doris's yellow coat on the player, who would fit into it twice. Its sleeves are wide and come down over the hands. On its
## peg it is in burrow_models.gd. It is nobody's garment in the wardrobe: see play/help_yourself.gd.

const Kit := preload("res://look/models/burrow_models.gd")
const ROUND := [[1.000, 0.150], [0.965, 0.225], [0.900, 0.285], [0.800, 0.320], [0.660, 0.350], [0.520, 0.380], [0.400, 0.410], [0.320, 0.425]]  ## How wide it is, from the neck to the hem.
const DEEP := 1.06  ## How deep, against how wide.

static var _made := {}


static func torso() -> Mesh:
	return _keep("torso", _torso)


static func arm(side: float) -> Mesh:
	return _keep("arm%d" % side, _sleeve.bind(side))


static func _keep(key: String, draw: Callable) -> Mesh:
	if not _made.has(key):
		var m := MeshKit.new(9)
		m.usual = "cloth"
		draw.call(m)
		_made[key] = m.mesh()
	return _made[key]


static func _on(a: float, y: float, off := 0.0) -> Vector3:
	var r: float = ROUND[-1][1]
	for i in ROUND.size() - 1:
		if y <= ROUND[i][0] and y >= ROUND[i + 1][0]:
			r = remap(y, ROUND[i][0], ROUND[i + 1][0], ROUND[i][1], ROUND[i + 1][1])
	r += off
	return Vector3(sin(a) * r, y, cos(a) * r * DEEP)


static func _torso(m: MeshKit) -> void:
	var c: Color = Kit.COAT
	var last: float = ROUND[-1][0]
	m.surf(30, 14, func(u: float, v: float) -> Vector3: return _on(u * TAU, lerpf(1.0, last, v), 0.030 * v * v * cos(u * TAU * 7.0)),
		func(u: float, v: float, _p: Vector3) -> Color: return c.darkened(0.16 * (0.5 - 0.5 * cos(u * TAU * 7.0)) * v), true)
	m.surf(30, 5, func(u: float, v: float) -> Vector3:  # The hem.
		var b := v * TAU
		return _on(u * TAU, last + 0.012 + 0.020 * sin(b), 0.030 * cos(u * TAU * 7.0) + 0.012 * cos(b)), c.darkened(0.14), true)
	ClothesModels._hips(m, ClothesModels.DENIM)
	m.surf(22, 7, func(u: float, v: float) -> Vector3:  # The collar, turned up.
		var a := lerpf(0.35, TAU - 0.35, u)
		var b := v * TAU
		return Vector3(sin(a) * (0.235 + 0.040 * cos(b)), 0.985 + 0.050 * sin(b), cos(a) * (0.235 + 0.040 * cos(b)) * DEEP), Kit.COLLAR, true)
	m.surf(8, 12, func(u: float, v: float) -> Vector3:  # One side over the other.
		var b := u * TAU
		return _on(0.06 + 0.13 * cos(b), lerpf(0.955, last, v), 0.030 * v * v + 0.016 * sin(b)), c.darkened(0.05), true)
	m.stuff = "brass"
	for i in 3:
		m.ball(_on(0.06, 0.800 - 0.150 * i, 0.022 + 0.008 * i), 0.030, HomeKit.CREAM, 8, 5)
	m.stuff = ""


## As an arm in ClothesModels, but nothing of the hand is seen.
static func _sleeve(m: MeshKit, s: float) -> void:
	m.tube([Vector3(s * -0.04, 0.06, 0), Vector3(s * 0.01, 0.04, 0), Vector3(s * 0.09, -0.03, 0), Vector3(s * 0.16, -0.14, 0), Vector3(s * 0.205, -0.27, 0.015), Vector3(s * 0.225, -0.38, 0.03), Vector3(s * 0.235, -0.45, 0.04)],
		[0.03, 0.095, 0.118, 0.122, 0.122, 0.130, 0.136], Kit.COAT.darkened(0.07), 12, 14)
	m.ball(Vector3(s * 0.236, -0.452, 0.04), Vector3(0.114, 0.012, 0.114), Kit.COLLAR.darkened(0.25), 12, 4)
