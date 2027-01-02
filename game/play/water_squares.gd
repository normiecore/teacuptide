class_name WaterSquares
extends RefCounted
## The squares that something would water, lit in blue while it is carried to its place, and again while its buttons lie beside
## it: a rain barrel, a jug and a channel. Nobody could tell before how far any of them reaches. One drawing, like FreeSquares.

const SHOWS := 7.0  ## How fast they come and go.
const CLEAR := 0.5
const BLUE := Color("6fc4e6")
const Garden := preload("res://play/home/garden.gd")
const BARREL := "rain_barrel"

var game: Node
var _lit: MultiMeshInstance3D
var _of := []  ## [what, which way round, where]: what they were laid out for.
var _there := 0.0


func _init(main: Node) -> void:
	game = main


## How many squares to each side this waters, or 0.
static func reach(id: String) -> int:
	if id == BARREL:
		return Garden.REACH
	if id == ClayThings.JUG:
		return ClayThings.REACH
	return int(Workshop.REACH[id.trim_prefix("channel_")]) if Workshop.is_channel(id) else 0


## The squares round these on the same level, and not those it stands on.
static func of(sim: Sim, id: String, covers: Array) -> Array:
	var far := reach(id)
	var out := {}
	if far > 0:
		for at: Vector2i in covers:
			for x in range(-far, far + 1):
				for y in range(-far, far + 1):
					var tile := at + Vector2i(x, y)
					if tile not in covers and sim.terrace_of(tile) != "" and sim.terrace_of(tile) == sim.terrace_of(at):
						out[tile] = true
	return out.keys()


## Once a frame. `job` is what is carried.
func step(job: Dictionary, dt: float) -> void:
	var what := {}
	if job.get("tile") != null and not job.get("stow", false) and not job.get("on_wall", false):
		what = {"id": str(job.get("id", "")), "turn": int(job.get("turn", 0)), "tile": job.tile}
	elif job.is_empty():
		var beside: Dictionary = game.arrange.shown_for()
		if not beside.is_empty() and beside.has("tile"):
			what = {"id": beside.id, "turn": int(beside.get("turn", 0)), "tile": Sim.tile_of(beside)}
	var on: bool = not what.is_empty() and reach(what.id) > 0 and not game.rooms.on()
	_there = move_toward(_there, float(on), dt * SHOWS)
	if _there <= 0.0:
		if is_instance_valid(_lit):
			_lit.visible = false
		return
	if not is_instance_valid(_lit):
		_make()
	if _lit.get_parent() != game.home:
		_lit.reparent(game.home, false)
		_of = []
	_lit.visible = true
	(_lit.material_override as StandardMaterial3D).albedo_color = Color(BLUE, CLEAR * _there)
	if on and _of != [what.id, what.turn, what.tile]:
		_of = [what.id, what.turn, what.tile]
		FreeSquares.lay(_lit.multimesh, of(game.sim, what.id, game.sim.cells(what.id, what.tile, what.turn)), game.home)


func count() -> int:
	return _lit.multimesh.visible_instance_count if is_instance_valid(_lit) and _lit.visible else 0


func _make() -> void:
	_lit = FreeSquares.drawing(false)
	game.home.add_child(_lit)
