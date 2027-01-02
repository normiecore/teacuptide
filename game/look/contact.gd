class_name Contact
extends MeshInstance3D
## The soft dark patches where things meet the ground. Without them things look pasted on. All the patches of one
## scene are a single sheet, so they cost one draw however many there are.

const UNDER := {"tarp_shelter": [1.15, 1.05, 0.70], "bench": [1.0, 0.36, 0.75], "short_bench": [0.52, 0.36, 0.75], "long_bench": [1.48, 0.36, 0.75], "lantern": [0.36, 0.36, 0.78], "table": [0.60, 0.56, 0.80], "long_table": [1.08, 0.56, 0.80],
	"water_bowl": [0.52, 0.52, 0.80], "pot": [0.52, 0.52, 0.80], "flat_stone": [0.50, 0.46, 0.72], "path": [0.56, 0.56, 0.42], "rug": [1.10, 1.10, 0.45], "small_rug": [0.52, 0.52, 0.45], "large_rug": [1.56, 1.50, 0.45],
	"fence": [0.58, 0.2, 0.65], "fire_ring": [0.62, 0.62, 0.80], "sewing_basket": [0.46, 0.44, 0.80],
	"hut": [1.45, 1.30, 0.85], "cottage": [1.95, 1.35, 0.85], "small_pond": [1.10, 1.10, 0.70], "burrow_box": [0.56, 0.52, 0.80], "arbour": [1.15, 0.50, 0.50],
	"low_wall": [0.60, 0.30, 0.75], "steps": [0.58, 0.56, 0.42], "little_boat": [1.05, 0.55, 0.82], "keepsake_shelf": [0.60, 0.34, 0.70], "low_shelf": [1.04, 0.34, 0.70], "tall_shelf": [0.60, 0.34, 0.70], "wide_shelf": [1.04, 0.34, 0.70], "doorstep_shell": [0.30, 0.26, 0.78], "tea_dresser": [0.54, 0.32, 0.80],
	"sandcastle": [1.05, 1.05, 0.70], "feast_table": [1.50, 0.62, 0.70], "parcel": [0.34, 0.30, 0.80], "guest_book": [0.30, 0.26, 0.80], "half_shell": [0.32, 0.26, 0.78], "deep_bell": [0.50, 0.34, 0.70], "humming_shell": [0.22, 0.20, 0.78], "big_teapot": [0.33, 0.33, 0.78], "tin_bath": [0.43, 0.29, 0.80], "first_cup": [0.36, 0.36, 0.80], "ferry_bucket": [0.33, 0.33, 0.80], "door_lamp": [0.26, 0.24, 0.80],
	"small_sandcastle": [0.52, 0.34, 0.75], "small_driftwood_arch": [0.52, 0.34, 0.75], "small_lantern_string": [0.52, 0.34, 0.75], "small_feast_table": [0.52, 0.34, 0.75], "patchwork": [1.12, 1.12, 0.50], "patchwork_cushion": [0.44, 0.44, 0.80]}
const POSTS := ["washing_line", "short_washing_line", "long_washing_line", "hammock", "driftwood_arch", "lantern_string"]  ## These touch the ground at two ends.

const LEAVES := 0.5  ## How dark it is under a tree.
const SOIL := 0.92  ## How much of the ground dark soil covers.

static var _paint: ShaderMaterial
var _points := PackedVector3Array()
var _uvs := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func _init() -> void:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = load("res://look/shaders/contact.gdshader")
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func clear() -> void:
	_points.clear()
	_uvs.clear()
	_colors.clear()
	_indices.clear()


## `half` is how far it reaches each way.
func add(at: Transform3D, half: Vector2, dark: float) -> void:
	var k := _points.size()
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_points.append(at * Vector3(c.x * half.x, 0.03, c.y * half.y))
		_uvs.append(c * 0.5 + Vector2(0.5, 0.5))
		_colors.append(Color(1, 1, 1, dark))
	_indices.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


## The light and dark under a tree, over these places: [[middle of a square, how many squares it lies from the trunk], ...].
func add_leaves(places: Array) -> void:
	for place: Array in places:
		var k := _points.size()
		for c: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			_points.append(place[0] + Vector3(c.x, 0.028, c.y))
			_uvs.append((c + Vector2(place[1])) / 3.0 + Vector2(0.5, 0.5))
			_colors.append(Color(0, 1, 1, LEAVES))
		_indices.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


## Dark soil that has been dug in round a plant.
func add_soil(at: Transform3D, half := 0.47) -> void:
	add(at, Vector2.ONE * half, SOIL)
	for i in 4:
		_colors[-1 - i] = Color(1, 0, 1, SOIL)


func add_thing(at: Transform3D, id: String, stage: int) -> void:
	if stage >= 0:
		add(at, Vector2.ONE * (0.34 + 0.12 * stage), 0.72)
	elif Sites.is_site(id):
		return  # Only string and stakes, for most of its time.
	elif id in POSTS:
		var end: float = ObjectModels.LINES[id][0] - 0.08 if ObjectModels.LINES.has(id) else 1.3
		for x: float in [-end, end]:
			add(at.translated_local(Vector3(x, 0, 0)), Vector2(0.32, 0.32), 0.75)
	else:
		var u: Array = UNDER.get(id, [0.45, 0.45, 0.6]) if FurnitureModels.fact("UNDER", id) == null else FurnitureModels.fact("UNDER", id)
		if u.is_empty() or u[0] is Array:  # Several feet, or none.
			for foot: Array in u:
				add(at.translated_local(Vector3(foot[0], 0, foot[1])), Vector2(foot[2], foot[3]), foot[4])
			return
		add(at, Vector2(u[0], u[1]), u[2])


func finish() -> void:
	var m := ArrayMesh.new()
	if not _points.is_empty():
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _points
		a[Mesh.ARRAY_TEX_UV] = _uvs
		a[Mesh.ARRAY_COLOR] = _colors
		a[Mesh.ARRAY_INDEX] = _indices
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh = m


## One patch that moves with a person or an animal.
static func under(node: Node3D, half: Vector2, dark: float) -> Contact:
	var c := Contact.new()
	c.add(Transform3D.IDENTITY, half, dark)
	c.finish()
	node.add_child(c)
	return c
