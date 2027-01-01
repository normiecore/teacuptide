extends RefCounted
## What is held and stood on in the scenes of the side stories (data/views/beside.json), for play/view_things.gd.

const Wedding := preload("res://look/models/story/things_beside_3.gd")

static var _made := {}


static func has(id: String) -> bool:
	return id in ["cake", "blanket", "party_table", "chair"]


static func mesh(id: String) -> Mesh:
	if not _made.has(id):
		var m := MeshKit.new(hash(id) % 1000)
		match id:
			"cake": Wedding.cake(m, Vector3.ZERO, false)
			"blanket":
				Wedding.blanket(m, Vector3.ZERO)
				Wedding.scarf(m, Vector3(0.02, 0.30, 0.0))
			"party_table": Wedding.draw(m, "party_cut", Transform3D.IDENTITY, Callable())
			"chair": _chair(m)
		_made[id] = m.mesh()
	return _made[id]


static func _chair(m: MeshKit) -> void:
	m.stuff = "wood"
	var wood := Color("9a7650")
	for x: float in [-0.15, 0.15]:
		for z: float in [-0.14, 0.14]:
			m.stick(Vector3(x * 1.12, 0, z * 1.12), Vector3(x, 0.34, z), 0.022, wood, 7)
		m.stick(Vector3(x, 0.34, -0.14), Vector3(x * 1.05, 0.74, -0.20), 0.020, wood, 7)
	m.box(Vector3(0, 0.355, 0), Vector3(0.38, 0.035, 0.35), wood.lightened(0.10), Vector3.ZERO, 0.008)
	for y: float in [0.52, 0.66]:
		m.box(Vector3(0, y, -0.175 - (y - 0.52) * 0.15), Vector3(0.32, 0.055, 0.02), wood.lightened(0.05), Vector3.ZERO, 0.006)
	m.stuff = ""
