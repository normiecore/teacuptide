class_name BankShells
extends Node
## The young shells that lie on the sandbanks at the bay (core/bay.gd), one on each: touching one, hearing what its ground is
## like, and seeing the whole home on it full grown, standing where it lies. Nothing here changes the home.

const FAR := 190.0  ## Metres from the eye. Beyond that the humps on the horizon stand for them (look/landmarks.gd).
const YOUNG := 0.52  ## How large one lies there, beside what it grows into: as large as the first that the crab carried.
const SINKS := 0.35  ## How deep the sand has it.
const LOOKS := {"yaw": -0.75, "pitch": 0.27, "distance": 84.0, "fov": 46.0, "lift": 1.0}  ## At one that is full grown.
const TURNS := [0.55, 1.6, 0.06, 1.2, 0.0]

var game: Node
var shells := {}  ## Number of the shell (data/shells.json) to the one that lies there.
var shown := 0  ## The one the home is being looked at on, or 0.
var _grown: LoneShell
var _was := {}  ## How the view was before.
var _turning := false
var _next: Array = []  ## Still to be put down, one each frame.
var _to_join: Array[LoneShell] = []
var _begun := false
var _look_in := 2.0


func _init(main: Node) -> void:
	game = main


func on() -> bool:
	return shown != 0


## Another home is on the screen.
func anew() -> void:
	_put_away()
	for n: int in shells:
		shells[n].queue_free()
	shells.clear()
	_next.clear()
	_to_join.clear()
	_begun = false


func step(dt: float) -> void:
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = 2.0
		if not game.sim.seen(Bay.NEWS) and not game.sim.is_walking() and Bay.is_open(game.sim):
			game.sim.mark_seen(Bay.NEWS)
			if not game.sim.been_to(Bay.PLACE):
				game.nipper.later(game.nipper._fill(game.words.bay.news, {}))
	if on() and (game.mode != game.Mode.SHORE or game.shore == null) and not _turning:
		_put_away()
	var near: bool = Bay.is_open(game.here_sim()) and game.view.global_position.distance_to(Bay.landing().origin) < FAR
	if near and not _begun:
		_begun = true
		_next = Bay.lying()
	elif near and not _next.is_empty():
		var n: int = _next.pop_front()
		shells[n] = _put(n)
	elif not _to_join.is_empty() and not _to_join[0].home.join_some():  # Or four gardens would take more to draw than the whole beach.
		_to_join.pop_front()
	for n: int in shells:
		shells[n].visible = near and not on()


func all_there() -> bool:
	return _begun and _next.is_empty()


func _put(n: int) -> LoneShell:
	var one := LoneShell.new()
	game.look.stage.add_child(one)
	var at := Bay.bank_of(n)
	one.transform = Bay.landing() * Transform3D(Basis(Vector3.UP, at[1]) * Basis(Vector3.RIGHT, 0.03) * Basis.from_scale(Vector3.ONE * YOUNG), at[0] - Vector3(0, SINKS, 0))
	one.build(game.look, game.content, {"nth": n}, Shell.heights({"shell": {"nth": n}}).keys(), game.clock.now())
	_to_join.append(one)
	return one


# --- Touching one ---------------------------------------------------------------------------------------------------


## Whether a touch is on one of them, with nothing nearer than `gap` metres in front of it. They walk up to it first.
func tap(origin: Vector3, ray: Vector3, gap := INF) -> bool:
	var best := gap
	var found := 0
	for n: int in shells:
		if shells[n].visible:
			var far: float = Ashore.along([shells[n].body] as Array[MeshInstance3D], origin, ray)
			if far < best:
				best = far
				found = n
	if found == 0:
		return false
	game.sound.play("knock")
	var shore: Shore = game.shore
	game.walker.go([Bay.before(found)] as Array[Vector2i], false, func() -> void:
		if game.shore == shore and game.walker.tile == Bay.before(found):
			var mouth: Vector3 = shells[found].global_position - game.person.global_position
			game.person.global_rotation = Vector3(0, atan2(mouth.x, mouth.z), 0)
			ask(found))
	return true


func ask(n: int) -> void:
	var words: Dictionary = game.words.bay
	game.hud.open_choice("%s. %s" % [Shell.NEWER[n].name, words.ground[str(n)]], [[words.look, show_home.bind(n)], [words.not_yet, game.hud.close]])


# --- The home on it ---------------------------------------------------------------------------------------------------


## The page turns, and it stands there full grown with everything from home on it.
func show_home(n: int) -> void:
	game.hud.close()
	if _turning or on() or not shells.has(n) or game.mode != game.Mode.SHORE:
		return
	_turning = true
	await game._turn_page(func() -> void:
		if game.mode != game.Mode.SHORE or not shells.has(n):
			return
		shown = n
		game.sim.mark_seen(Bay.LOOKED)
		_grown = LoneShell.new()
		game.look.stage.add_child(_grown)
		_grown.transform = shells[n].transform.orthonormalized()
		_grown.carry(game.look, Moving.preview(game.sim, n))
		_grown.home.join_now()
		_was = game.view.kept()
		game.view.frame(LOOKS.merged({"yaw": -LOOKS.yaw}, true) if Bay.bank_of(n)[1] > 0.0 else LOOKS, TURNS)  # Never with the crab in front.
		game.person.visible = false
		game.hud.show_dial(false)
		game.hud.show_satchel(false)
		game.view.cut())
	_turning = false
	if on():
		game.hud.say(game.words.bay.looking, 6.0)


## Where the view goes while the home is looked at.
func aim(dt: float) -> void:
	game.view.follow(dt, _grown.global_rotation.y, _grown.global_transform * Vector3(0, 6.0, -10.0))


## Any touch brings back the beach.
func tapped() -> void:
	var n := shown
	game.view.blink()
	_put_away()
	ask(n)


func _put_away() -> void:
	if not on():
		return
	shown = 0
	_grown.queue_free()
	_grown = null
	game.person.visible = true
	if game.mode == game.Mode.SHORE:
		game.view.unframe(game.ashore.shot(), _was)
		game.hud.show_dial(true)
		game.hud.show_satchel(true)
