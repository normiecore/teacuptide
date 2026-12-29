extends HomeSet
## What Doris digs up and swaps (core/shop.gd). Each piece does what others of its kind do, and those are in indoors.gd.


func touch(thing: Dictionary, _at: Vector2) -> bool:
	var indoors: HomeSet = game.furniture.sets.indoors
	match thing.id:
		"hoop_chair", "button_couch":
			sit(thing)
		"frilled_lamp":
			indoors.switch_lamp(thing)
		"painted_drawers", "shell_wardrobe":
			go_to(thing, indoors._clothes.bind(thing))
		"oval_mirror":
			indoors._before(thing, indoors._clothes.bind(thing))
		"letter_desk":
			go_to(thing, func() -> void:
				if indoors.tales().is_empty():
					say("no_letters")
				else:
					indoors._read())
		_:
			return false
	return true
