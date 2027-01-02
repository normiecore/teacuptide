class_name RoomPastime
extends Pastime
## A room that is walked into from a beach, with the page turning on the way in and on the way out. It stands high over the
## place, where nothing else is. What each room has in it is in its own file: this is only the door.

var words: Dictionary
var seen_as := ""  ## What the save calls having been in here.
var words_for := 5.5  ## Seconds the first words stay.
var _root: Node3D
var _busy := false
var _leaving := false  ## While the page turns on the way out.
var _run := 0  ## Goes up each time they come or go, so that what was under way knows to stop.


## How often what is in here has been done.
func _told() -> int:
	return 0


func _door_sound(_out: bool) -> void:
	game.sound.play("step")


func enter(shore: Shore) -> void:
	if on or not may_begin(shore):
		return
	_run += 1
	var run := _run
	game.hud.close()
	game.hud.hush()
	_door_sound(false)
	game.set_mode(game.Mode.MOVING)
	await game._turn_page(func() -> void:
		if run == _run and game.mode == game.Mode.MOVING and game.shore == shore:
			start())
	if run != _run:
		return
	if not on:
		if game.mode == game.Mode.MOVING and game.shore == shore:
			game.set_mode(game.Mode.VISITING if game.together.away.on() else game.Mode.SHORE)
		return
	await pause(0.9)
	if run != _run:
		return
	var first: bool = not game.sim.seen(seen_as)
	game.sim.mark_seen(seen_as)
	Story.goes_in(game.sim, seen_as, game.clock.now())
	var greeting := _greeting(first)
	if greeting != "":
		say(greeting, words_for)
	_came_in(first)


## What is said as they come in, or "" where somebody else speaks first.
func _greeting(first: bool) -> String:
	return words.first if first else (words.again if _told() < 3 else words.after)


## They are in, and the first words are up.
func _came_in(_first: bool) -> void:
	pass


## Whether going back only leaves something in the room, so that they are still in it.
func _back_from_something() -> bool:
	return false


func back() -> void:
	if not on or _leaving or _back_from_something():
		return
	_leaving = true
	_busy = true  # Nothing in here answers a hand any more, and nothing that was coming is said on the way out.
	_run += 1
	var run := _run
	_door_sound(true)
	await game._turn_page(func() -> void:
		if run == _run and on:
			leave())


func ended() -> void:
	_run += 1
	_count()
	_busy = false
	_leaving = false
	_let_go()
	game.walker.stop()
	game.person.action = ""
	var shore: Shore = game.shore
	game.person.reparent(shore if shore else game.home, false)
	if shore:
		_step_out(shore)
	game.look.show_outside(true)
	game.weather.visible = true
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_forget()
	game.view.cut()


## Nipper's words for having done it often enough.
func _count() -> void:
	pass


## Whatever was in the hand, or under way.
func _let_go() -> void:
	pass


## Where they stand when they come out.
func _step_out(_shore: Shore) -> void:
	pass


## What stood in the room is gone.
func _forget() -> void:
	pass
