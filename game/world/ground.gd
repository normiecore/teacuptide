class_name Ground
extends RefCounted
## What you walk on in every landing: sand in banks, turf and rock in slabs, boards over water. The meshes are made
## beforehand by tools/make_ground.py from Shore.LAYOUTS. After changing a layout, run that again.

const PER_TILE := 8  ## Heights stored for each metre.
const NEVER := 999.0

static var _heights := {}


## Where the hill begins beside a place, in the space of its landing: least x and z, most x and z. NEVER is a side where
## something else carries on. The Middle and the dunes run into each other in the same way.
static func hill(place: String) -> Vector4:
	if place in ["burrows", "bay", "bay_far"]:  # Inside the hill, and out at sea.
		return Vector4(-NEVER, -NEVER, NEVER, NEVER)
	var from: Vector2i = Shore.ORIGIN.get(place, Vector2i.ZERO)
	return Vector4(-NEVER if Shore.BESIDE.has(place) else from.x - 8.0,
		-NEVER if Shore.INLAND.has(place) and place != "dunes" or Shore.UP.has(place) else from.y - 8.0,
		NEVER if Shore.ASIDE.has(place) else from.x + 8.0,
		from.y + 8.0 if place == "middle" else NEVER)


static func draw(place: String, look: Look) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "ground"
	node.mesh = load("res://look/ground/%s.res" % place)
	node.material_override = look.ground
	node.set_instance_shader_parameter("hill", hill(place))
	node.set_meta("no_shadow", true)  # Its own soft light already darkens every foot and corner.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Height of the ground at a point in the landing's space. Banks slope and
## outlines are rounded, so near the edge of a tile this is not what Shore.tile_height says. Below 0 is water.
static func height(place: String, x: float, z: float) -> float:
	if not _heights.has(place):
		_heights[place] = (load("res://look/ground/%s.res" % place) as Mesh).get_meta("heights")
	var from: Vector2i = Shore.ORIGIN.get(place, Vector2i.ZERO)
	var i := clampi(floori((x + 8.0 - from.x) * PER_TILE), 0, Shore.SIZE * PER_TILE - 1)
	var j := clampi(floori((z + 8.0 - from.y) * PER_TILE), 0, Shore.SIZE * PER_TILE - 1)
	return _heights[place][j * Shore.SIZE * PER_TILE + i]
