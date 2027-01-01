extends "res://tests/faults.gd"
## A call comes in, the screen is locked, or the phone ends the game: whatever was going on, nothing is lost or stuck.
##   scripts/test.py faults_interrupt


## An early home with room in it and one more thing standing in the garden.
func garden_with(id: String, tile: Vector2i) -> Dictionary:
	var state := Homes.early()
	state.home.items = [{"id": id, "from_place": "long_sand", "skin": null, "uid": 90, "tile": [tile.x, tile.y], "turn": 0,
		"placed_utc": state.created_utc, "placed_at": "long_sand", "memory": null}]
	state.home.plants = []
	state.home.next_uid = 91
	state.steps_seen.append_array(["nipper", "packed"])
	return state


## The round picture at the top left, which opens the list.
func tap_sign(finger := 0) -> void:
	var at: Vector2 = main.hud.note.middle()
	touch(at, true, finger)
	await process_frame
	touch(at, false, finger)
	await process_frame


## A day goes by with the phone in a pocket, and the game notices at once.
func a_day_later() -> void:
	await put_away(24.0)
	main._tick_in = 0.0
	await wait(4.0)


## Fingers that were down when the game was put away never say that they have let go. They used to count for ever, so that
## no touch was a tap any more, and what was in the hand stayed there.
func case_put_away_with_fingers_down() -> void:
	await open_home(garden_with("bench", Vector2i(2, 4)))
	touch(Vector2(150, 420), true, 0)
	touch(Vector2(240, 420), true, 1)
	await process_frame
	await put_away()
	main.hud.note.tucked = true
	await tap_sign()
	check(main.crabs.book is HopePage, "a touch on the picture still opens the list")
	main.crabs.close_book()
	await wait(1.0)
	touch(on_screen(main.home.things[90].global_position + Vector3(0, 0.25, 0)), true)
	await until(func() -> bool: return main.hands.busy(), "holding the bench lifts it")
	slide_to(Vector2(260, 420), Vector2(180, 440))
	await wait(0.5)
	await put_away()
	await wait(1.0)
	check(not main.hands.busy() and Sim.tile_of(sim.by_uid(90)) == Vector2i(2, 4), "the bench is back where it stood")
	main.hud.note.tucked = true
	await tap_sign(1)
	check(main.crabs.book is HopePage, "any finger will do")


## The crab used to go on wading in after everybody was home again, and stood on the beach with its claw out from then on.
func case_a_day_away_while_going_ashore() -> void:
	await open_home(Homes.early())
	main.ashore.go_down()
	await until(func() -> bool: return main.crab.offer > 0.1, "the claw comes up")
	await a_day_later()
	check(main.mode == main.Mode.HOME, "the player is at home")
	check(main.ashore.near == 0.0 and main.crab.offer == 0.0, "the crab stands where it rests (%.2f in, claw %.2f)" % [main.ashore.near, main.crab.offer])


## Coming back in the middle of the jump onto the claw used to leave the player hanging in the air, far from home.
func case_a_day_away_in_the_middle_of_a_jump() -> void:
	await open_home(Homes.early())
	main.ashore.go_down()
	await until(func() -> bool: return main.crab.offer >= 1.0 and not main.walker.is_walking() and main.person.position.distance_to(main.home.tile_middle(main.walker.tile)) > 0.2, "the jump begins")
	await a_day_later()
	var off: float = main.person.position.distance_to(main.home.tile_middle(main.walker.tile))
	check(off < 0.1, "the player stands on the ground, %.1f from it" % off)


## Whoever was in the hut a day ago used to be nowhere to be seen.
func case_a_day_away_indoors() -> void:
	await open_home(garden_with("hut", Vector2i(1, 1)))
	main.stories.go_in(sim.by_uid(90))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME, "going into the hut", 40.0)
	await a_day_later()
	check(not main.rooms.on() and main.stories.inside < 0 and main.person.visible and main.home.visible, "the player can be seen again")


## They used to stand on top of whatever they had been sitting on.
func case_a_day_away_on_a_bench() -> void:
	await open_home(garden_with("bench", Vector2i(2, 4)))
	main.uses.sit(sim.by_uid(90))
	await until(func() -> bool: return main.person.action == "sit", "sitting down")
	await wait(0.5)
	await a_day_later()
	check(main.person.position.distance_to(main.home.tile_middle(main.walker.tile)) < 0.1, "the player stands on the ground")


## Between the first water and the crab's name there are some seconds. Ended in them, the game never asked again.
func case_closed_before_the_crab_has_a_name() -> void:
	Story.switch(false)  # With it the first morning is another: story_hour_test.gd.
	await open_home()
	await tap_at(Vector2(200, 250))
	await until(func() -> bool: return main._woken and main.person.action == "", "the first touch wakes you")
	await wait(1.0)
	await tap_at(on_screen(main.home.things[int(sim.state.home.plants[0].uid)].global_position))
	await until(func() -> bool: return sim.seen("water"), "the seedling is watered")
	main.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	var kept: Dictionary = main.save_file.read()
	await until(func() -> bool: return button("You choose") != null, "the crab asks for a name")
	await press("You choose")
	await open_home(kept)
	check(sim.state.crab.name == "", "it was closed before that")
	await until(func() -> bool: return button("You choose") != null, "Nipper asks what the crab is called", 15.0)
	await press("You choose")
	check(sim.state.crab.name != "" and not main.hud.is_open(), "the crab has its name")


## The bowl was gone from the first bite and did good only with the last one.
func case_closed_in_the_middle_of_a_meal() -> void:
	var state := garden_with("bench", Vector2i(2, 4))
	state.kitchen = {"dishes": {"berry_cakes": 1}, "recipes_utc": {}, "fed_until_utc": null, "hot_until_utc": null}
	await open_home(state)
	main.cooking.eat("berry_cakes")
	await until(func() -> bool: return Kitchen.bowls(sim, "berry_cakes") == 0, "the first bite")
	main.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	check(main.save_file.read().kitchen.fed_until_utc != null, "a bowl that is gone has been eaten")
	await wait(3.0)
	check(not main.person.eating > 0.0, "and the bowl is put down")


## Words said while a book lay over them ran out before the book was closed, and nobody ever saw them.
func case_words_under_a_page_wait() -> void:
	await open_home()
	main.hopes.open_page()
	await wait(0.5)
	check(main.crabs.book is HopePage, "the list is open")
	main.hud.say("Old crust falls away.", 4.0)
	await wait(8.0)
	main.crabs.close_book()
	await wait(1.0)
	check(main.hud.toast_text() == "Old crust falls away." and main.hud._said.modulate.a > 0.9, "what was said meanwhile can be read once it is closed")
	await wait(5.0)
	check(main.hud.toast_text() != "Old crust falls away.", "and then goes as always")
