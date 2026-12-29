class_name NewShell
extends Node
## The larger shell that lies empty in the shallows at Long Sand, for whoever is on the beach or at home beside it: touching it,
## seeing the home on it, and saying when to move. After that, the old shell on the sand. The rules are in core/moving.gd, and
## what is carried over is in play/moving_day.gd.

const EMPTY := Vector3(36, -2.6, 156)  ## In the world. The beach is round z = 136 and the crab rests at (0, 0, 163).
const EMPTY_YAW := -0.9
const LEFT := Vector3(16.5, -0.7, 150)
const LEFT_YAW := 0.55
const FAR := 130.0  ## Metres from the eye. Beyond that a hill or the haze has it anyway.

var game: Node
var empty: LoneShell
var left: LoneShell
var sim: Sim = null  ## A copy of the rules, with the home on the new shell, while it is being looked at.
var home: Home = null
var moves := false  ## The page is turning for the move itself.
var _look_in := 0.0
var _turning := false


func _init(main: Node) -> void:
	game = main


func on() -> bool:
	return home != null


## Another home is on the screen, or it has just moved.
func anew() -> void:
	_forget()
	for one: LoneShell in [empty, left]:
		if one:
			one.queue_free()
	empty = null
	left = null
	_look_in = 0.0


func step(dt: float) -> void:
	if moves:
		return
	if on():
		if game.mode != game.Mode.LOOKING and not _turning:
			_back()
		return
	_look_in -= dt
	if _look_in > 0.0:
		return
	_look_in = 0.5
	if game.sim.state.crab.place != Moving.PLACE or game.sim.is_walking():  # It is there when they come, and never appears.
		Moving.look_out(game.sim)
	var near: bool = game.together.away.on() == false and game.view.global_position.distance_to(EMPTY) < FAR
	if near and empty == null and Moving.is_there(game.sim):
		empty = _put({"nth": 2}, Shell.SECOND.keys(), EMPTY, EMPTY_YAW)
	if near and left == null and Shell.is_second(game.sim.state) and game.sim.seen(Moving.MOVED):
		var was := Shell.old(game.sim.state)
		left = _put({"paint": was.paint}, was.terraces, LEFT, LEFT_YAW)
	for one: LoneShell in [empty, left]:
		if one:
			one.visible = near


func _put(shell: Dictionary, terraces: Array, at: Vector3, yaw: float) -> LoneShell:
	var one := LoneShell.new()
	game.look.stage.add_child(one)
	one.position = at
	one.rotation = Vector3(0.05, yaw, -0.04)
	one.build(game.look, game.content, shell, terraces, game.clock.now())
	return one


# --- Touching it ----------------------------------------------------------------------------------------------------


## Whether a touch is on the empty shell, with nothing nearer than `gap` metres in front of it.
func tap(origin: Vector3, ray: Vector3, gap := INF) -> bool:
	if empty == null or not empty.visible or empty.along(origin, ray) >= gap:
		return false
	game.sound.play("knock")
	ask()
	return true


func ask() -> void:
	var words: Dictionary = game.words.new_shell
	game.sim.mark_seen("shell_met")
	var ways := [[words.look, show]]
	if game.sim.seen(Moving.LOOKED):
		ways.append([words.move, _sure])
	ways.append([words.not_yet, game.hud.close])
	game.hud.open_choice(game.nipper._fill(words.again if game.sim.seen(Moving.LOOKED) else words.first, {}), ways)


func _sure() -> void:
	var words: Dictionary = game.words.new_shell
	game.hud.open_choice(game.nipper._fill(words.sure, {}), [[words.move, game.moving_day.begin], [words.not_yet, game.hud.close]])


# --- Seeing the home on it --------------------------------------------------------------------------------------------


## The page turns, and the whole home stands on the new shell, seen from as far away as the crab is.
func show() -> void:
	game.hud.close()
	if _turning or on() or not Moving.is_there(game.sim):
		return
	_turning = true
	await game._turn_page(func() -> void:
		game.ashore.leave_now()
		sim = Moving.preview(game.sim)
		home = Home.new()
		game.crab.back.add_child(home)
		home.build(game.look, sim)
		home.refresh()
		home.join_now()
		game.home.visible = false
		if empty:
			empty.visible = false
		game.set_mode(game.Mode.LOOKING)
		game.view.cut())
	_turning = false
	game.sim.mark_seen(Moving.LOOKED)
	game.hud.say(game.nipper._fill(game.words.new_shell.looking, {}), 6.0)


## Whatever ends the look brings the home back as it is, and asks nothing.
func _back() -> void:
	_turning = true
	game.view.blink()
	_forget()
	_turning = false


func _forget() -> void:
	if home:
		home.queue_free()
		game.home.visible = true
	home = null
	sim = null
	_look_in = 0.0


## A touch while they look at it.
func tapped() -> void:
	_back()
	game.set_mode(game.Mode.HOME)
	ask()
