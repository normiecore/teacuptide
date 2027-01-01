class_name NewShell
extends Node
## The larger shell that lies empty in the shallows at Long Sand, for whoever is on the beach or at home beside it: touching it,
## seeing the home on it, and saying when to move. After that, the old shell on the sand. The rules are in core/moving.gd, and
## what is carried over is in play/moving_day.gd.

const EMPTY := Vector3(36, -3.4, 156)  ## In the world. The beach is round z = 136 and the crab rests at (0, 0, 163).
const EMPTY_YAW := -0.9
const LEFT := LodgingModels.LIES + Vector3(0, -2.3, 0)  ## Where the empty one lay, nearer in and with its mouth to the beach.
## Small crabs who would like a larger shell too, the biggest first: [kind, age while they wait, age once each has moved up one].
const QUEUE := [["dapple", "grand", "grand"], ["mudpie", "grown", "grand"], ["teacup", "grown", "grown"], ["berry", "little", "grown"]]
const QUEUE_FROM := Vector2(12.6, 4.1)  ## On the sand, as the beach counts, and the way the line goes.
const QUEUE_ON := Vector2(-1.0, 0.06)
const QUEUE_FAR := 45.0
## What whoever lives in the old one has put on top: [what, square, turn].
const THEIRS := [["hut", Vector2i(0, 0), 0], ["washing_line", Vector2i(3, 4), 0], ["lantern", Vector2i(5, 1), 0], ["pot", Vector2i(4, 0), 0]]
const TOWED := "story:towed"  ## Among the steps: the one from the bay has been brought here.
const FAR := 130.0  ## Metres from the eye. Beyond that a hill or the haze has it anyway.

var game: Node
var empty: LoneShell
var left: LoneShell
var sim: Sim = null  ## A copy of the rules, with the home on the new shell, while it is being looked at.
var home: Home = null
var moves := false  ## The page is turning for the move itself.
var _whose: Sim = null  ## Whose island it is.
var _queue: Array[SmallCrabFigure] = []
var _front: Node3D  ## The floor in the mouth of the old one and the way out to it, with whatever whoever lives there has built.
var _lived_in := []
var _look_in := 0.0
var _turning := false


func _init(main: Node) -> void:
	game = main


## Whether the empty one lies there to be seen.
func is_out() -> bool:
	return empty != null and empty.visible


func on() -> bool:
	return home != null


## Another home is on the screen, or it has just moved.
func anew() -> void:
	_forget()
	for one: LoneShell in [empty, left]:
		if one:
			one.queue_free()
	for f in _queue:
		if is_instance_valid(f):
			f.queue_free()
	_queue.clear()
	if is_instance_valid(_front):
		_front.queue_free()
	_front = null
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
	_live(dt)
	_look_in -= dt
	if _look_in > 0.0:
		return
	_look_in = 0.5
	if game.sim.state.crab.place != Moving.PLACE or game.sim.is_walking():  # It is there when they come, and never appears.
		if Moving.look_out(game.sim):
			game.nipper.later(game.nipper._fill(game.words.new_shell.news, {}))
	var whose: Sim = game.here_sim()
	if whose != _whose:  # Another island, with another shell on its beach or none.
		anew()
		_whose = whose
	var near: bool = game.view.global_position.distance_to(EMPTY) < FAR
	if Raising.is_towed(game.sim) and not game.sim.is_walking() and game.sim.state.crab.place == Moving.PLACE and not game.sim.seen(TOWED):
		game.sim.mark_seen(TOWED)
		game.sim.mark_seen(Moving.FOUND)
	if near and empty == null and whose == game.sim and Moving.is_there(whose) and not game.towing.is_under_way():
		if Raising.is_towed(whose):
			empty = Towing.raised(game, whose)
			empty.position = EMPTY
			empty.rotation = Vector3(0.05, EMPTY_YAW, -0.04)
		else:
			empty = _put({"nth": 2}, Shell.SECOND.keys(), EMPTY, EMPTY_YAW)
	if near and left == null and Shell.is_second(whose.state):
		var was := Shell.old(whose.state)
		_lived_in = Lodgers.all(whose)
		left = _put({"paint": was.paint}, was.terraces, LEFT, LodgingModels.YAW, THEIRS if not _lived_in.is_empty() else [])
		_build_front(was.paint)
	if whose == game.sim and game.mode == game.Mode.HOME:
		_somebody_comes()
	for one: LoneShell in [empty, left]:
		if one:
			one.visible = near
	if _front:
		_front.visible = near


## The page isn't turned for it: it is there the next time that anybody looks.
func _somebody_comes() -> void:
	var who := Lodgers.look_out(game.sim)
	if who == "":
		return
	game.nipper.later(game.nipper._fill(game.words.lodging.news[who], {}))
	anew()


func _build_front(paint: Array) -> void:
	_front = Node3D.new()
	game.look.stage.add_child(_front)
	game.look.put(LodgingModels.outdoors(Shell.colour(paint[0]), not _lived_in.is_empty()), _front, Vector3.ZERO, true)
	_front.transform = LodgingModels.lies()


## The light in its window, once somebody lives there.
func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	if _front and _front.visible and not _lived_in.is_empty():
		var at := _front.transform * Vector3(0.9, 1.6, 1.9)
		out.append(Vector4(at.x, at.y, at.z, 1.0))
	return out


# --- Going in ---------------------------------------------------------------------------------------------------------


## They walk out along the planks while the page turns.
func _go_in(shore: Shore) -> void:
	if game.together.party or not whose_is_ours():
		game.hud.say(game.words.lodging.company, 4.0)
		return
	game.pastimes.named("lodging").enter(shore)


func out_of_the_mouth() -> void:
	var beach: Shore = game.ashore.part()
	game.walker.enter(LodgingModels.FROM, beach.at, beach.can_walk)
	game.person.rotation.y = -0.6


## They stand on the sand and look at it.
func _line_up() -> void:
	var beach: Shore = game.ashore.shores.long_sand
	for i in QUEUE.size():
		var who: Array = QUEUE[i]
		var f := SmallCrabFigure.new()
		beach.add_child(f)
		f.dress(game.look, who[0], who[1] if empty else who[2], "smooth", i, Color.WHITE)
		var at := QUEUE_FROM + QUEUE_ON * i * 0.8
		f.set_meta("at", Vector3(at.x, beach.floor_at(at.x, at.y), at.y))
		_queue.append(f)


func _live(dt: float) -> void:
	var there := is_out() or left != null and left.visible
	if there and _queue.is_empty():
		_line_up()
	for i in _queue.size():
		var f := _queue[i]
		var at: Vector3 = f.get_meta("at")
		f.visible = there and game.view.global_position.distance_to(f.global_position if f.position != Vector3.ZERO else f.get_parent().to_global(at)) < QUEUE_FAR
		if f.visible:
			f.position = at
			f.rotation.y = 0.9
			f.step(dt, game.time() + i * 1.7, at, 0.9)


## How far a touch is from the nearest of them.
func gap(at: Vector2) -> float:
	var out := INF
	for f in _queue:
		if f.visible:
			out = minf(out, game.screen_gap(f.global_position + Vector3(0, 0.2, 0), at))
	return out


func tap_queue() -> bool:
	game.sound.play("tap")
	for f in _queue:
		f.play("wave" if randf() < 0.4 else "look_out")
	game.hud.say(game.words.new_shell.queue if empty else game.words.new_shell.queue_after, 5.0)
	return true


func _put(shell: Dictionary, terraces: Array, at: Vector3, yaw: float, things := []) -> LoneShell:
	var one := LoneShell.new()
	game.look.stage.add_child(one)
	one.position = at
	one.rotation = Vector3(0.05, yaw, -0.04)
	one.build(game.look, game.content, shell, terraces, game.clock.now(), things)
	return one


# --- Touching it ----------------------------------------------------------------------------------------------------


## Whether a touch is on the empty shell, with nothing nearer than `gap` metres in front of it.
func tap(origin: Vector3, ray: Vector3, gap := INF) -> bool:
	if left and left.visible and left.along(origin, ray) < gap:
		var shore: Shore = game.shore
		game.sound.play("step")
		game.walker.go([LodgingModels.FROM] as Array[Vector2i], false, func() -> void:
			if game.shore == shore and game.walker.tile == LodgingModels.FROM:
				_go_in(shore))
		return true
	if empty == null or not empty.visible or empty.along(origin, ray) >= gap:
		return false
	game.sound.play("knock")
	ask()
	return true


func whose_is_ours() -> bool:
	return _whose == game.sim


func ask() -> void:
	var words: Dictionary = game.words.new_shell
	game.sim.mark_seen("shell_met")
	var ways := [[words.look, show]]
	if game.sim.seen(Moving.LOOKED) and (not Story.on or Story.has_ended(game.sim, 4) or game.sim.seen("story:packed")):  # In the story there is packing to do first.
		ways.append([words.move, _sure])
	ways.append([words.not_yet, game.hud.close])
	game.hud.open_choice(game.nipper._fill(_about_it(words), {}), ways)


func _about_it(words: Dictionary) -> String:
	if not game.sim.seen(Moving.LOOKED):
		return words.raised if Raising.is_towed(game.sim) else words.first
	return words.again if not Raising.is_towed(game.sim) else (game.bank_shells.how_it_fits(Raising.mine(game.sim)) + " " + words.raised_again).strip_edges()


func _sure() -> void:
	var words: Dictionary = game.words.new_shell
	game.hud.open_choice(game.nipper._fill(before_moving(), {}), [[words.move, game.moving_day.begin], [words.not_yet, game.hud.close]])


# --- Seeing the home on it --------------------------------------------------------------------------------------------


## The page turns, and the whole home stands on the new shell, seen from as far away as the crab is.
func show() -> void:
	game.hud.close()
	if _turning or on() or not Moving.is_there(game.sim):
		return
	_turning = true
	await game._turn_page(func() -> void:
		game.ashore.leave_now()
		var which := Moving.which(game.sim)
		sim = Moving.preview(game.sim, which[0], which[1])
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


## What is said before they say yes. Only the shells from the bay can be lived on a second time, and nobody finds that out afterwards.
func before_moving() -> String:
	var words: Dictionary = game.words.new_shell
	if not Shell.has_moved(game.sim.state):
		return words.sure
	return words.sure_again if Shell.NEWER.has(Shell.nth(game.sim.state)) else words.sure_last
