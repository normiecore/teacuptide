extends HomeSet
## The rest of a bathroom and a living room, and what is said of a room that is for one thing (core/purpose.gd).

const Drawn := preload("res://look/models/home/parlour.gd")

var _washes := 0


func touch(thing: Dictionary, at: Vector2) -> bool:
	match thing.id:
		"washstand":
			_facing(thing, _wash.bind(thing))
		"folding_screen":
			_facing(thing, func() -> void:
				game.sound.effect("cloth", 1.0, 0.8)
				game.home.pop(int(thing.uid), 0.05, false)
				game.dressing.open_clothes())
		"towel_rail":
			if not Wardrobe.on_line(game.sim, int(thing.uid)).is_empty():
				game.dressing.ask_hung(thing, 0)
				return true
			go_to(thing, func() -> void:
				if _washing(thing):
					return
				gesture("tie", 0.9)
				game.sound.effect("cloth", 1.2, 0.7)
				game.home.pop(int(thing.uid), 0.06, false)
				say("dry", 3.0))
		"sofa", "long_sofa":
			sit(thing, tell_room)
		"low_table":
			if game.uses.on_clay(thing, at):
				return true
			go_to(thing, func() -> void:
				if not game.uses.holds_any(thing) and game.sim.state.bag.keepsakes.is_empty() and Shelf.pots_in_satchel(game.sim).is_empty():
					game.stories.say("shelf", 4.0)
				else:
					game.shelf.open(thing))
		"curtains":
			go_to(thing, func() -> void:
				keep(thing, "open", not Drawn.is_open(thing))
				gesture("tie", 0.5)
				game.sound.effect("cloth", 0.9, 0.9))
		_:
			return false
	return true


## A wet garment goes up on an empty rail. Returns whether there was one.
func _washing(rail: Dictionary) -> bool:
	var uid := int(rail.uid)
	if Laundry.to_hang(game.sim).is_empty() or not Wardrobe.on_line(game.sim, uid).is_empty():
		return false
	gesture("tie", 0.6)
	game.wash_day.hang_wet(uid, 0)
	game.hud.say(game.words.laundry.rail, 4.0)
	game.sound.effect("peg", 1.0, 0.6)
	game.home.refresh()
	return true


func _facing(thing: Dictionary, then: Callable) -> void:
	game.furniture.sets.indoors._before(thing, then)


func _wash(stand: Dictionary) -> void:
	gesture("splash", 1.1)
	game.sound.play("water")
	game.drip(node_of(stand).global_position + Vector3(0, 0.95, 0))
	game.home.pop(int(stand.uid), 0.05, false)
	if _washes % 4 == 0:
		say("wash", 3.0)
	_washes += 1
	await get_tree().create_timer(1.6).timeout
	if is_inside_tree() and not still(stand).is_empty() and not game.hud.is_open():
		tell_room()


## Whoever does what a room is for is told, once for each kind, what it is good for.
func tell_room() -> void:
	var kind := Purpose.of(game.sim, game.walker.tile)
	if kind != "" and not game.sim.seen("room:" + kind) and (kind != "bathroom" or _has("bath_tub")):
		game.sim.mark_seen("room:" + kind)
		say(kind, 6.0)


func _has(id: String) -> bool:
	var tiles := Inner.part_round(game.sim, game.walker.tile)
	return game.sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == id and tiles.has(Sim.tile_of(i)))


## They have got up from a bed. In a bedroom they are warm for a good while.
func slept() -> void:
	if Purpose.of(game.sim, game.walker.tile) == "bedroom":
		Kitchen.warm_up(game.sim, game.clock.now(), Purpose.LONGER)
		tell_room()
