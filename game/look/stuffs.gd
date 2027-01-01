class_name Stuffs
extends RefCounted
## What things are made of: the list in look/stuffs.json and its pictures in look/tex/stuffs.png, both made by
## tools/kiln/stuffs.py. MeshKit writes the number of a stuff on each point, and the paint shader reads its picture.

static var _all: Array = []
static var _number := {}


static func all() -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string("res://look/stuffs.json"))
		for i in _all.size():
			_number[_all[i].name] = i
	return _all


static func at(i: int) -> Dictionary:
	return all()[i]


static func number(id: String) -> int:
	if _all.is_empty():
		all()
	if not _number.has(id):
		push_error("Nothing is made of '%s'. The list is look/stuffs.json." % id)
	return _number.get(id, 0)


static var _pictures: TextureLayered


static func pictures() -> TextureLayered:
	if _pictures == null:
		_pictures = load("res://look/tex/stuffs.png")
		if OS.has_feature("editor") and RenderingServer.get_video_adapter_name().contains("llvmpipe"):
			# Drawing in software, as in the cloud: unpacking a compressed picture for every pixel would take most of the time.
			var plain: Array[Image] = []
			for i in _pictures.get_layers():
				var one := _pictures.get_layer_data(i)
				one.decompress()
				plain.append(one)
			_pictures = Texture2DArray.new()
			_pictures.create_from_images(plain)
	return _pictures


## Tells a paint about them.
static func give(paint: ShaderMaterial) -> void:
	var how := PackedVector4Array()
	var ink := PackedVector4Array()
	for each: Dictionary in all():
		how.append(Vector4(each.relief, each.pool, each.coat, each.layer))
		var c := Color(each.ink).srgb_to_linear()
		ink.append(Vector4(c.r, c.g, c.b, each.inked))
	how.resize(96)
	ink.resize(96)
	paint.set_shader_parameter("stuffs", pictures())
	paint.set_shader_parameter("stuff_how", how)
	paint.set_shader_parameter("stuff_ink", ink)
	paint.set_shader_parameter("round_here", load("res://look/tex/land.png"))


## Colours the models use for things that are always made of the same.
const KNOWN := {"a98a66": "wood", "7f624c": "wood", "c9b699": "wood", "b79a76": "wood", "8a6a52": "wood", "d2c3a6": "wood", "7a5f48": "wood", "e2cfa4": "rope", "b8b2a6": "stone",
	"56605f": "iron", "8b9384": "stone"}
static var _known: Array = []


## What a part is most likely made of, for the models that don't say. Better to say: `m.stuff = "wood"`.
static func guess(shape: String, c: Color, glow: float, sways: bool, usual := "clay") -> String:
	if glow <= -2.0:
		return "skin"
	var green := c.g > c.r * 1.02 and c.g > c.b * 1.12
	var grey := absf(c.r - c.g) < 0.07 and absf(c.g - c.b) < 0.09
	if glow < -1.5:  # Matt ground.
		if green or c.g > c.b * 1.35 and c.g > c.r * 0.97:
			return "grass"
		if grey:
			return "smooth" if c.v > 0.82 else "rock"
		if shape != "quad" and shape != "box":
			return "rock"
		return "soil" if c.v < 0.66 else "sand"
	if absf(glow) > 0.3:
		return "smooth"  # Lamps, windows and things that glow.
	if shape == "blade":
		return "leaf" if green or c.s > 0.35 and c.h > 0.09 and c.h < 0.2 else "petal"
	if shape == "sheet":
		return "leaf" if green and sways else (usual if green else "cloth")
	if green:
		return "leaf_clump" if sways and shape == "surf" else usual
	if _known.is_empty():
		for code: String in KNOWN:
			_known.append([Color(code), KNOWN[code]])
	for each: Array in _known:
		var k: Color = each[0]
		var bright := c.v / k.v
		if bright > 0.8 and bright < 1.2 and Vector3(c.r / c.v - k.r / k.v, c.g / c.v - k.g / k.v, c.b / c.v - k.b / k.v).length() < 0.05:
			return each[1]
	return usual
