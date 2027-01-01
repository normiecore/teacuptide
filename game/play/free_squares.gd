class_name FreeSquares
extends RefCounted
## While something is carried over the home, a thin line round every square it could stand on in that part of the garden, so
## that nobody has to find out by trying which of them are free. They are one drawing, however many there are.

const SHOWS := 7.0  ## How fast they come and go.
const CLEAR := 0.6  ## How much of them there is at most. The mark under the thing itself stays the plainest.

var game: Node
var _lines: MultiMeshInstance3D
var _of := []  ## [the places it fits, which way round, the part of the garden]: what they were laid out for.
var _there := 0.0


func _init(main: Node) -> void:
	game = main


## Once a frame. Without a job they fade.
func step(job: Dictionary, dt: float) -> void:
	var on: bool = job.has("fits") and job.get("tile") != null and not job.stow and not job.on_wall and not job.has("rims") and job.moved > Hands.STAYED
	_there = move_toward(_there, float(on), dt * SHOWS)
	if _there <= 0.0:
		if is_instance_valid(_lines):
			_lines.visible = false
		return
	if not is_instance_valid(_lines):
		_make()
	if _lines.get_parent() != game.home:
		_lines.reparent(game.home, false)
		_of = []
	_lines.visible = true
	(_lines.material_override as StandardMaterial3D).albedo_color.a = CLEAR * _there
	if on:
		_lay_out(job)


## The squares it may cover wherever it fits on this part of the garden. What it would change places with isn't free.
static func of(sim: Sim, job: Dictionary, covers: Callable) -> Array:
	var level := sim.terrace_of(job.tile) if sim.terrace_of(job.tile) != "" else Content.land_level(job.tile)
	var out := {}
	for t: Vector2i in job.fits:
		if job.get("swaps", {}).has(t) or (sim.terrace_of(t) if sim.terrace_of(t) != "" else Content.land_level(t)) != level:
			continue
		for cell: Vector2i in covers.call(t):
			out[cell] = true
	return out.keys()


func count() -> int:
	return _lines.multimesh.visible_instance_count if is_instance_valid(_lines) and _lines.visible else 0


func _lay_out(job: Dictionary) -> void:
	var now := [job.fits, job.turn, game.sim.terrace_of(job.tile)]
	if not _of.is_empty() and is_same(_of[0], now[0]) and _of[1] == now[1] and _of[2] == now[2]:
		return
	_of = now
	var cells := of(game.sim, job, func(t: Vector2i) -> Array: return game.hands._would_cover(job, job.get("crew", []), t))
	var many := _lines.multimesh
	if many.instance_count < cells.size():
		many.instance_count = cells.size() + 20
	many.visible_instance_count = cells.size()
	for i in cells.size():
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, game.home.tile_middle(cells[i]) + Vector3(0, 0.04, 0)))


func _make() -> void:
	var one: MeshInstance3D = HoldGround.sheet(true)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = one.mesh
	_lines = MultiMeshInstance3D.new()
	_lines.multimesh = many
	_lines.material_override = one.material_override
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	one.free()
	game.home.add_child(_lines)
