class_name FirstTouch
extends RefCounted
## The first things that are touched in a new home: the seedling, the water, and a name for the crab. main.gd holds it.

var game: Node


func _init(of: Node) -> void:
	game = of


## The first touch anywhere wakes you. After that the seedling is the only thing there is to try.
func _first_touch(at: Vector2) -> void:
	if not game._woken:
		game._woken = true
		if game.view.shot == "look":  # From the whole crab to whoever lies on it.
			game.view.recentre()
			game.view.shot = "wake"
			game.view.blink(0.06, 1.2)
		game.person.action = ""
		game.walker.enter(game.walker.tile, game.home.tile_middle, game.open_at_home)
		game.sound.play("step")
		game.crab.peek = 0.3
		game.nipper.say(game.words.nipper.hello, 9.0)
		_show_seedling()
		game.sim.mark_seen("nipper")
		return
	var plant: Dictionary = game.sim.state.home.plants[0]
	if game._watered:
		return
	if game.screen_gap(game.home.things[int(plant.uid)].global_position + Vector3(0, 0.3, 0), at) > 70.0:
		var tile: Variant = game.home.tile_under(game.view.project_ray_origin(at), game.view.project_ray_normal(at))
		if tile != null:
			game.sound.play("step")
			game.walker.go([tile] as Array[Vector2i], false)
		if tile == null or not game.hands.thing_at(at).is_empty():  # The young tree has green leaves and soil round it, so it is easily mistaken for the seedling.
			game.travel.untouched = -4.0
			game._nudge()
			_show_seedling()
		return
	game._watered = true
	game.hud.hush()
	game.walker.go([Sim.tile_of(plant)] as Array[Vector2i], true, _first_water.bind(plant))


## Which one is thirsty, without words: it stirs and Nipper points at it. Whoever has turned or moved the view until it is
## behind the shelter or out of the picture gets it back, because nothing else happens until it is watered.
func _show_seedling() -> void:
	var plant: Dictionary = game.sim.state.home.plants[0]
	var node: Node3D = game.home.things[int(plant.uid)]
	var at := node.global_position + Vector3(0, 0.3, 0)
	var size := game.get_viewport().get_visible_rect().size
	if game.view.is_position_behind(at) or not Rect2(30, 90, size.x - 60, size.y - 330).has_point(game.view.unproject_position(at)):
		game.view.turn = wrapf(game.view.turn, -PI, PI)
		game.view.ease_to({"turn": 0.0, "tilt": 0.0, "zoom": 1.0, "slide": Vector3.ZERO}, 0.9)
	else:
		game.nipper.point_out_if_hidden(int(plant.uid))
	game.nipper.body.point_at(at, 2.5)
	if game.less_motion():
		return
	var stirs: Tween = game.home.move(int(plant.uid))
	for tall: float in [1.3, 0.92, 1.22, 0.95, 1.0]:
		stirs.tween_property(node, "scale", Vector3(2.0 - tall, tall, 2.0 - tall) if tall < 1.0 else Vector3(1.0, tall, 1.0), 0.24).set_trans(Tween.TRANS_SINE)


func _first_water(plant: Dictionary) -> void:
	game._water(plant)
	await game.get_tree().create_timer(3.2).timeout
	if game.mode != game.Mode.WAKING:  # The phone was put away for a while, and they came back to the garden.
		return
	game.shake(2.4)
	game.sound.play("rumble")
	game.crab.sit = 0.0
	game.crab.drowsy = false
	await game.get_tree().create_timer(1.6).timeout
	if game.mode != game.Mode.WAKING:
		return
	game.crab.peek = 1.0
	game.set_mode(game.Mode.NAMING)
	await game.get_tree().create_timer(2.6).timeout
	while game.mode == game.Mode.NAMING and game.travel.untouched < 0.7:  # Or somebody still tapping would choose a name they never saw.
		await game.get_tree().process_frame
	if game.mode != game.Mode.NAMING:
		return
	ask_name(func() -> void:
		game.set_mode(game.Mode.HOME)
		game.nipper.later(game.words.nipper.named)
		game.story_play.parts[0].set_off(), game.words.nipper.name)


func ask_name(then: Callable, asks := "") -> void:
	var names: Array = game.words.crab_names.duplicate()
	names.shuffle()
	if game.sim.state.crab.name != "":  # Whoever only looked can keep the one it has.
		names.erase(game.sim.state.crab.name)
		names.push_front(game.sim.state.crab.name)
	var keep := func() -> void:  # What waits for a name goes on with the old one too, or the first morning stood still here.
		game.hud.close()
		then.call()
	game.hud.open_naming(names.slice(0, 6), func(chosen: String) -> void:
		game.sim.state.crab.name = chosen
		game.sim.dirty = true
		game.hud.close()
		then.call(), ["Nipper", asks] if asks != "" else ["", "What will you call it?"], keep if game.sim.state.crab.name != "" else Callable(), game.sim.state.crab.name)


## What the player is called: whatever they type, or one of a few names. Nothing has to be chosen. `then` takes the name if it
## is asked for friends to see.
func ask_you(asks: String, then := Callable()) -> void:
	var names: Array = Friends.offered().map(func(n: Array) -> String: return n[1])
	names.shuffle()
	if then.is_valid() and Friends.me(game.sim) != "":
		names.erase(Friends.me(game.sim))
		names.push_front(Friends.me(game.sim))
	game.hud.open_naming(names.slice(0, 6), then if then.is_valid() else func(chosen: String) -> void:
		if FitName.is_blank(Friends.tidy_call(chosen)):
			ask_you(game.words.nipper.you_unread)
			return
		Friends.call_me(game.sim, chosen)
		game.together.tell_name()
		game.hud.close()
		game.nipper.say(game.words.nipper.you_are)
		game.save(), ["" if then.is_valid() else "Nipper", asks], game.hud.close)
