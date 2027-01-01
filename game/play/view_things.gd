class_name ViewThings
extends RefCounted
## The things that people hold and touch in a scene that takes the view (play/scene_view.gd), by name: {"model": "thing", "thing": "cup"}.

const MORE := ["res://play/view_things_middle.gd", "res://play/view_things_late.gd", "res://play/view_things_beside.gd", "res://play/view_things_beside_late.gd", "res://play/view_things_opening_night.gd"]  ## Others with has() and mesh(), asked for what isn't here.

static var _made := {}


static func has(id: String) -> bool:
	return id in ["cup", "teapot", "towel", "hooks"] or SceneSets.other(MORE, id) != null


static func mesh(id: String) -> Mesh:
	var other := SceneSets.other(MORE, id)
	if other:
		return other.call("mesh", id)
	if not _made.has(id):
		var m := MeshKit.new(hash(id) % 1000)
		Callable(ViewThings, "_" + id).call(m)
		_made[id] = m.mesh()
	return _made[id]


static func _cup(m: MeshKit) -> void:
	CupboardModels.cup(m, 0.34)


static func _teapot(m: MeshKit) -> void:
	m.stuff = "thrown"
	Thumbs.teapot(m)
	m.stuff = ""


static func _towel(m: MeshKit) -> void:
	m.stuff = "cloth"
	for i in 3:
		m.box(Vector3(0, 0.022 + i * 0.040, 0), Vector3(0.34 - i * 0.008, 0.038, 0.25 - i * 0.006), Color("f2ead8") if i != 1 else Color("e6dcc6"), Vector3(0, 0.02 * i, 0), 0.012)
	m.box(Vector3(0.10, 0.064, 0), Vector3(0.035, 0.125, 0.256), Color("4f86b0"), Vector3.ZERO, 0.008)
	m.stuff = ""


## A row on a board, each with its cup but the fourth, where the wall behind is paler. The wall is at z 0.
static func _hooks(m: MeshKit) -> void:
	m.stuff = "wood"
	m.box(Vector3(0, 0.30, 0.02), Vector3(1.62, 0.13, 0.035), Color("a98a66"), Vector3.ZERO, 0.008)
	m.stuff = ""
	m.ball(Vector3(0.13, 0.10, 0.004), Vector3(0.105, 0.115, 0.006), Color("f6efdd"), 28, 14)
	var blues := ["3f6fb0", "6fa3cf", "2d4f86", "", "86b9c9", "4d7f9f"]
	for i in 6:
		var x := -0.65 + i * 0.26
		m.tube([Vector3(x, 0.315, 0.03), Vector3(x, 0.30, 0.085), Vector3(x, 0.255, 0.095), Vector3(x, 0.245, 0.065)], [0.008, 0.008, 0.008, 0.007], Color("6b6f73"), 6, 8)
		if blues[i] != "":
			_hung(m, Vector3(x, 0.235, 0.085), Color(blues[i]))


static func _hung(m: MeshKit, at: Vector3, blue: Color) -> void:
	m.stuff = "thrown"
	# It hangs by its handle, mouth to the side.
	var turned := Basis(Vector3.BACK, -1.20)
	var middle := at + Vector3(0.0, -0.13, 0.0)
	m.surf(18, 8, func(u: float, v: float) -> Vector3:
		var r: float = lerpf(0.040, 0.076, pow(v, 0.6))
		return middle + turned * Vector3(cos(u * TAU) * r, (v - 0.5) * 0.105, sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color: return Color("f8f2e4") if v > 0.55 and v < 0.75 else blue, true, true)
	m.surf(18, 5, func(u: float, v: float) -> Vector3:
		var r: float = lerpf(0.01, 0.072, pow(v, 0.5))
		return middle + turned * Vector3(cos(u * TAU) * r, (v - 0.45) * 0.10, sin(u * TAU) * r), Color("f3ecdb"), true, false)
	m.tube([middle + turned * Vector3(-0.062, 0.03, 0), at, middle + turned * Vector3(-0.056, -0.035, 0)], [0.009, 0.009, 0.009], blue, 6, 10)
	m.stuff = ""
