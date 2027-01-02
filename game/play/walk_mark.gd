class_name WalkMark
extends Node
## Where somebody is walking to after a touch on bare ground: a soft round ring there, until they have nearly arrived. It is
## the answer to that touch and no hint (the star and the trail are those), so it never comes by itself, and a touch that is
## about a thing has the thing's own answer instead. Round, and the colour of sand: the squares mean where something fits.

const SOON := 0.3  ## Seconds after a touch that a walk still belongs to it.
const CLEAR := 0.9
const COMES := 0.14
const GOES := 0.35
const WIDE := 0.62
const LIGHT := Color("fff3d2")

var game: Node
var _ring: MeshInstance3D
var _errand := -1
var _to := Vector2i(-99, 0)
var _there := 0.0


func _init(main: Node) -> void:
	game = main


func is_on() -> bool:
	return _to.x > -99


func step(dt: float) -> void:
	var walker: Walker = game.walker
	if walker.errand != _errand:
		_errand = walker.errand
		_to = Vector2i(-99, 0)
		if game.mode in [game.Mode.HOME, game.Mode.SHORE, game.Mode.VISITING] and game.since_tap() < SOON and walker.is_going_to_ground():
			_to = walker.ends_at()
			_lay()
	if is_on() and (not walker.is_walking() or walker.next_tile() == _to):
		_to = Vector2i(-99, 0)
	_there = move_toward(_there, float(is_on()), dt / (COMES if is_on() else GOES))
	if not is_instance_valid(_ring):
		return
	_ring.visible = _there > 0.0
	(_ring.material_override as StandardMaterial3D).albedo_color.a = CLEAR * _there
	_ring.scale = Vector3.ONE * (1.0 if game.less_motion() else lerpf(1.25, 1.0, smoothstep(0.0, 1.0, _there)) if is_on() else 1.0)


func _lay() -> void:
	if not is_instance_valid(_ring):
		_ring = _drawn()
	var ground: Node = game.person.get_parent()
	if _ring.get_parent() != ground:
		if _ring.get_parent():
			_ring.get_parent().remove_child(_ring)
		ground.add_child(_ring)
	_ring.position = game.walker.middle_of(_to) + Vector3(0, 0.05, 0)
	_there = 0.0


static func _drawn() -> MeshInstance3D:
	var out := HoldGround.sheet(true)
	var n := 64
	var image := Image.create(n, n, true, Image.FORMAT_RGBA8)
	for x in n:
		for y in n:
			var far := (Vector2(x + 0.5, y + 0.5) / n - Vector2(0.5, 0.5)).length()
			image.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - absf(far - 0.41) / 0.075, 0.0, 1.0)))
	image.generate_mipmaps()
	(out.mesh as PlaneMesh).size = Vector2.ONE * WIDE
	var paint: StandardMaterial3D = out.material_override
	paint.albedo_texture = ImageTexture.create_from_image(image)
	paint.albedo_color = Color(LIGHT, 0.0)
	out.set_meta("no_shadow", true)
	return out
