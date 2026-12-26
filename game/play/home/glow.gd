extends HomeSet
## Lights made of other things. A touch lights them or puts them out.


func touch(thing: Dictionary, _at: Vector2) -> bool:
	if Hanging.of(thing.id) != "paper_lantern":
		return false
	var on: bool = game.sim.switch(thing)
	game.sound.effect("lamp_on" if on else "lamp_off", 1.0, 0.9)
	game.buzz(0.15)
	game.home.refresh()
	used(thing)
	if on and (game.look.night > 0.35 or game.light_now() == "night") and not game.sim.seen("told:paper_lantern"):
		game.sim.mark_seen("told:paper_lantern")
		say("first", 4.5)
	return true
