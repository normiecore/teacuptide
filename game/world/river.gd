class_name River
extends RefCounted
## The river the kayaks go down: from the still pool at the landing high in the valley, over the fall and into the Green
## Pool. Its course is made by tools/river.py together with the bed it lies in, and kept in data/river.json. Everything here
## is in the space of River Mouth's landing, which `Island.landing(PLACE)` puts into the world.
##
## `s` is always how far down it, in metres, and `u` how far from the middle, to the left bank when below 0.

const PLACE := "river_mouth"
const DATA := "res://data/river.json"
const FILL := 0.10  ## How much of the bank the water covers, so that no gap shows.
## Stones standing in it: how far down, how far from the middle, how big, and how high.
const STONES := [[10.5, 1.35, 0.55, 0.5], [16.5, -1.25, 0.6, 0.55], [23.0, 0.35, 1.0, 1.0], [31.0, -1.2, 0.55, 0.5], [39.5, 1.2, 0.8, 0.8], [46.5, -1.1, 0.55, 0.5],
	[54.5, -0.4, 1.05, 1.0], [62.5, 1.15, 0.55, 0.5], [68.5, -1.2, 0.6, 0.6], [75.5, 1.35, 0.7, 0.7], [101.5, 0.55, 1.05, 1.0], [108.5, -1.15, 0.5, 0.5],
	[117.0, -0.45, 0.9, 0.9], [125.5, 1.1, 0.5, 0.45]]
const LIPS := 5  ## Rows of water over the edge.
const LANDS := Vector3(0.1, 0.30, -18.4)  ## Where somebody comes down who goes over the fall.

static var gap := 0.5
static var landing := Vector3.ZERO  ## The middle of the level ground beside the still pool.
static var _line: Array[Vector3] = []
static var _wide := PackedFloat32Array()
static var _fast := PackedFloat32Array()


static func _read() -> void:
	if not _line.is_empty():
		return
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	gap = kept.gap
	for p: Array in kept.line:
		_line.append(Vector3(p[0], p[2], p[1]))
		_wide.append(p[3])
	for i in _line.size():
		var a := _line[maxi(i - 2, 0)]
		var b := _line[mini(i + 2, _line.size() - 1)]
		_fast.append(clampf((a.y - b.y) / maxf(a.distance_to(b), 0.1) * 1.9, 0.0, 1.0))
	landing = Vector3(kept.landing[0], _line[0].y + 0.42, kept.landing[1])


static func long() -> float:
	_read()
	return (_line.size() - 1) * gap


static func _part(s: float) -> Array:
	_read()
	var at := clampf(s / gap, 0.0, _line.size() - 1.001)
	return [int(at), at - int(at)]


## The middle of the water. Before its beginning and after its end it goes straight on.
static func at(s: float) -> Vector3:
	var k := _part(s)
	return _line[k[0]].lerp(_line[k[0] + 1], k[1])


static func wide(s: float) -> float:
	var k := _part(s)
	return lerpf(_wide[k[0]], _wide[k[0] + 1], k[1])


## 0 where it lies still, to 1 where it all but falls.
static func fast(s: float) -> float:
	var k := _part(s)
	return lerpf(_fast[k[0]], _fast[k[0] + 1], k[1])


## Level, and one long: the way it runs,
static func ahead(s: float) -> Vector3:
	var d := at(s + 0.6) - at(s - 0.6)
	return Vector3(d.x, 0, d.z).normalized()


## and across it, to the right of whoever goes down.
static func across(s: float) -> Vector3:
	var d := ahead(s)
	return Vector3(-d.z, 0, d.x)


## How high the waves stand there. They don't move: the water goes through them.
static func wave(s: float, u: float) -> float:
	var q := fast(s)
	var flat_out := smoothstep(0.75, 0.95, q)  # On the slide the water lies smooth.
	return (0.15 * sin(s * 1.55 + 0.5 * sin(u * 1.3)) + 0.08 * sin(s * 2.8 + u * 2.0)) * smoothstep(0.12, 0.5, q) * (1.0 - 0.75 * flat_out)


## The top of the water at a point.
static func top(s: float, u: float) -> Vector3:
	return at(s) + across(s) * u + Vector3(0, wave(s, u), 0)


## The line that goes well clear of every stone, for whoever leaves the paddle alone.
static func clear(s: float) -> float:
	var u := 0.0
	for r: Array in STONES:
		var near: float = exp(-pow((s - r[0] + 0.6) / 3.2, 2.0))
		var side := -1.0 if r[1] > 0.0 else 1.0
		u += near * (r[1] + side * (r[2] + 0.95))
	var room := maxf(wide(s) - 0.7, 0.0)
	return clampf(u, -room, room)


## The water itself. From home and the beaches a rough copy will do; `fine` is for whoever is on it.
static func water(look: Look, fine: bool) -> MeshInstance3D:
	_read()
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var many := 13 if fine else 5
	var each := gap if fine else 1.5
	var rows := int(long() / each) + 1
	for j in rows:
		var s := minf(j * each, long())
		var w := wide(s) + FILL
		for i in many:
			var u := (i * 2.0 / (many - 1) - 1.0) * w
			var p := top(s, u)
			var foam := 0.0
			for r: Array in STONES if fine else []:
				var down: float = s - r[0]
				if down < -2.5 or down > 7.0:
					continue
				var off: float = u - r[1]
				var tail: float = exp(-pow(off / (r[2] * 0.8 + maxf(down, 0.0) * 0.10), 2.0)) * exp(-maxf(down - 0.6, 0.0) * 0.6) * float(down > -r[2] - 0.5)
				foam = maxf(foam, tail * lerpf(0.55, 0.95, smoothstep(0.05, 0.4, fast(s))))
				p.y += 0.14 * exp(-pow((down + r[2]) / 0.6, 2.0) - pow(off / r[2], 2.0)) * smoothstep(0.05, 0.4, fast(s))
			points.append(p)
			colors.append(Color(absf(i * 2.0 / (many - 1) - 1.0), fast(s), foam))
			uvs.append(Vector2(u, s))
	var last := at(long())
	for j in LIPS:  # On over the edge, until the fall in the Green Pool takes it from there.
		var k := (j + 1.0) / LIPS
		for i in many:
			var u := i * 2.0 / (many - 1) - 1.0
			points.append(last + Vector3(u * lerpf(wide(long()) + FILL, 1.12, k), wave(long(), 0.0) * (1.0 - k) - 0.12 * k - 0.95 * k * k, 1.15 * k))
			colors.append(Color(absf(u), 1.0, 0.0))
			uvs.append(Vector2(u * wide(long()), long() + 1.5 * k))
	for j in rows + LIPS - 1:
		for i in many - 1:
			var b := j * many + i
			indices.append_array([b, b + 1, b + many, b + 1, b + many + 1, b + many])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = "river" if fine else "stream"
	node.transform = Island.landing(PLACE)
	node.mesh = mesh
	node.material_override = ShaderMaterial.new()
	node.material_override.shader = load("res://look/shaders/river.gdshader")
	node.material_override.set_shader_parameter("waves", look.waves)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not fine:
		look.set_far(node)
	return node
