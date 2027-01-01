class_name RopeLine
extends RefCounted
## The rope from the Green Pool up to the landing over the river, by way of a tall post on the hillside, and what goes up and
## down on it. One line of the rope takes people up. The other brings down whatever pulls them. Everything is in the space of
## River Mouth's landing. The posts the player walks up to are in look/models/rope_models.gd.

const Models := preload("res://look/models/rope_models.gd")
const HALFWAY := Vector2(-6.7, -47.2)  ## Where the tall post stands,
const HALFWAY_HIGH := 30.0  ## and how high its wheels are.
const TOP := Vector2(-6.4, -99.4)
const TOP_OVER := 5.6  ## The last wheel over the landing. A basket is let down from it at the end.
const SAGS := 0.7
const WHEEL := 0.17  ## How big the wheels are,
const OVER := 0.38  ## and how far over the rope the beam is that they hang from.
const APART := 2.1  ## Metres between the two lines. A basket passes the posts with room to spare.

static var _posts: Array[Vector3] = []


## The wheels: at the pool, halfway and at the landing.
static func posts() -> Array[Vector3]:
	if _posts.is_empty():
		var foot := pool_post()
		_posts = [foot + Vector3(0, Models.HIGH + 0.11, 0), Vector3(HALFWAY.x, HALFWAY_HIGH, HALFWAY.y), Vector3(TOP.x, River.landing.y + TOP_OVER, TOP.y)]
	return _posts


## Where the post at the pool stands. GreenPool._rope_at puts it there.
static func pool_post() -> Vector3:
	River.long()
	return Vector3(-6.86, Shore.tile_height(River.PLACE, Vector2i(1, -4)), -12.06)


static func long() -> float:
	var p := posts()
	return p[0].distance_to(p[1]) + p[1].distance_to(p[2])


## Where the rope is, `far` metres up it. `down` is the other line.
static func at(far: float, down := false) -> Vector3:
	var p := posts()
	var first := p[0].distance_to(p[1])
	var i := 0 if far < first else 1
	var k := clampf(far / first if i == 0 else (far - first) / p[1].distance_to(p[2]), 0.0, 1.0)
	var on := p[i].lerp(p[i + 1], k) - Vector3(0, SAGS * 4.0 * k * (1.0 - k), 0)
	if down:
		on.x += APART * (smoothstep(0.0, 0.25, k) if i == 0 else 1.0)
	return on


## Seen from everywhere: both lines, the tall post, and the one at the landing with its arm.
static func build(look: Look) -> MeshInstance3D:
	var m := MeshKit.new(61)
	m.keep_shape = true
	var p := posts()
	var on := Island.landing(River.PLACE)
	for down: bool in [false, true]:
		var line := []
		var thick := []
		for i in 21:
			line.append(at(long() * i / 20.0, down))
			thick.append(0.030)
		m.tube(line, thick, Models.ROPE, 4, 20)
	for i in [1, 2]:
		var top: Vector3 = p[i]
		var here := on * top
		var foot := Vector3(top.x + APART * 0.5, Island.ground(here.x, here.z) - 0.4, top.z - 0.25)
		var head := Vector3(foot.x, top.y + 0.62, foot.z)
		m.stuff = "wood"
		m.tube([foot, foot.lerp(head, 0.5) + Vector3(0.08, 0, 0), head], [0.24, 0.19, 0.14], Models.WOOD, 8, 6)
		for side: float in [-1.0, 1.0]:
			m.stick(foot + (Vector3(side * 1.5, 0.1, -0.7) if i == 1 else Vector3(side * 0.7, 0.1, -1.3)), foot.lerp(head, 0.42), 0.09, Models.WOOD.darkened(0.08), 6)
		m.stick(Vector3(top.x - 0.4, top.y + OVER, foot.z), Vector3(top.x + APART + 0.4, top.y + OVER, foot.z), 0.10, Models.WOOD, 7)
		m.stuff = "smooth"
		for x: float in [0.0, APART]:
			var hub := Vector3(top.x + x, top.y - WHEEL, top.z)  # The rope goes over it.
			m.tube([hub + Vector3(0.09, 0, 0), hub + Vector3(0.11, WHEEL + 0.1, -0.05), Vector3(hub.x + 0.02, top.y + OVER, foot.z)], [0.022, 0.022, 0.022], Color("8a6547"), 6, 6)
			m.tube([hub - Vector3(0.05, 0, 0), hub + Vector3(0.05, 0, 0)], [WHEEL, WHEEL], Color("c9803a"), 12, 1)
		m.stuff = ""
		for j in 3:  # The same blue as on the post below.
			m.blade(head - Vector3(0, 0.2 + 0.25 * j, 0), Vector3(0.5, -0.12, 0.1 * j), 0.09, Models.BLUES[j], Models.BLUES[j].lightened(0.25), 0.3, 0.05)
	var node := MeshInstance3D.new()
	node.name = "rope_line"
	node.transform = on
	node.mesh = m.mesh()
	node.material_override = look.paint
	look.set_far(node)
	return node
