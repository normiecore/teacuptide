extends HomeSet
## Boxes and baskets with something in them. A touch opens the picnic hamper or closes it. What it is for ashore is in
## play/outdoors.gd.


func touch(thing: Dictionary, _at: Vector2) -> bool:
	if thing.id != "picnic_hamper":
		return false
	go_to(thing, func() -> void:
		var open: bool = game.sim.switch(thing)
		gesture("tie", 0.5)
		game.sound.effect("cloth", 1.1 if open else 0.9, 0.9)
		game.buzz(0.15)
		game.home.refresh()
		game.home.pop(int(thing.uid), 0.05, false)
		if open and not game.sim.seen("told:picnic_hamper"):
			game.sim.mark_seen("told:picnic_hamper")
			say("first", 5.0))
	return true
