extends HomeSet
## The sailing boat in the garden. A touch takes it out (play/pastimes/sailing.gd), or says why not now. Its rules are in
## core/sail_boat.gd.

const Models := preload("res://look/models/home/boat.gd")


func touch(thing: Dictionary, _at: Vector2) -> bool:
	if thing.id != SailBoat.ID:
		return false
	go_to(thing, _launch.bind(thing), false)
	return true


func _launch(thing: Dictionary) -> void:
	thing = still(thing)
	if thing.is_empty() or game.mode != game.Mode.HOME or game.hud.is_open():
		return
	var light: String = game.light_now() if not GladysNear.is_near(game.sim) else "dusk"  # Their own light is behind them, and hers in front.
	var no := SailBoat.stops(thing, light, game.crab_is_moving(), game.together.in_company())
	if no != "":
		game.home.pop(int(thing.uid), 0.03, false)
		say(no, 6.0, {"crab": game.crab_name(), "Crab": game.sentence_name()})
		game.hands.keep_warm(int(thing.uid))
		return
	used(thing)
	game.pastimes.named("sailing").go_out(thing)
