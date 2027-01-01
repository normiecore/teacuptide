extends "res://tests/faults.gd"
## The letters in bottles while the story is on: one on each shore until it is picked up, one at home as a part begins, each read in
## its turn, and the tide's own every few days beside them.
##   scripts/test.py story_beside_6      With a folder: a picture of each.

const StoryPath := preload("res://tests/story_path.gd")


func _init() -> void:
	Story.switch(true)
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func own() -> Node:
	return main.story_play.parts["beside_6"]


func begins(place: String, part := 1, edit := Callable()) -> void:
	var state: Dictionary = StoryPath.at_part(main.content, part).state.duplicate(true)
	var now: float = main.clock.now()
	var next: String = "grass_shoulder" if place == "long_sand" else "long_sand"
	state.crab.merge({"place": place, "next_place": next, "state": "resting", "walk_started_utc": null, "arrived_utc": now - 100.0, "leaves_utc": now + 40.0 * 3600.0, "name": "Pebble", "walks": 3}, true)
	state.visit.number = 4
	state.last_seen_utc = now - 5.0
	state.tides = {"now": "", "drawn_utc": now - 10.0, "done": true, "seen_utc": {}, "last_utc": {}, "times": {}, "letters": 0}
	state.story.letters_at = {}
	if edit.is_valid():
		edit.call(state)
	await open_home(state)
	main._approach = 0.0
	main.ideas_on = false
	main.light_override = "day"


func picks(which: Node3D, what: String) -> void:
	var before := int(Tides.of(sim).letters)
	check(is_instance_valid(which), "a bottle lies there: " + what)
	if not is_instance_valid(which):
		return
	own().tap(Vector2.ZERO)
	await until(func() -> bool: return int(Tides.of(sim).letters) == before + 1, "picked up: " + what, 30.0)
	await until(func() -> bool: return main.hud.is_open(), "and read", 10.0)
	await wait(0.6)
	await picture("letter_" + what)
	for i in 12:
		if not main.hud.is_open():
			break
		var no := buttons(main.hud).filter(func(b: Button) -> bool: return b.text == "Not this time")
		if not no.is_empty():
			await press("Not this time")
		else:
			await tap_at(Vector2(195, 760))
		await wait(0.4)
	check(not main.hud.is_open(), "the page is closed again")


func case_on_every_shore() -> void:
	for place: String in ["long_sand", "grass_shoulder", "river_mouth"]:
		await on_shore(place)


func case_on_the_others() -> void:
	for place: String in ["washing_cove", "sounding_caves"]:
		await on_shore(place)
	await begins("river_mouth")
	check(ShoreLetters.lies_on(sim, "green_pool"), "one lies by the pool")


func on_shore(place: String) -> void:
	await begins(place)
	await down()
	await wait(2.5)
	check(own()._where[0] == place or not is_instance_valid(own()._ashore), "on this shore")
	if place == "long_sand" and is_instance_valid(own()._ashore):
		await picture("letter_lies")
	await picks(own()._ashore, place)
	check(not ShoreLetters.lies_on(sim, place), "and no second one there")
	await wait(2.0)
	check(not is_instance_valid(own()._ashore) or own()._where[0] != place, "nothing is left on the sand")


func case_at_home() -> void:
	await begins("long_sand", 2, func(state: Dictionary) -> void: state.story.letters_at = {"long_sand": true})
	main._woken = true
	main.set_mode(main.Mode.HOME)
	await wait(3.0)
	main.hud.close()
	check(ShoreLetters.at_home(sim) == "part_2", "one for the second part")
	await until(func() -> bool: return is_instance_valid(own()._home), "a bottle by the front", 10.0)
	await picture("letter_home")
	await picks(own()._home, "home")
	check(ShoreLetters.at_home(sim) == "", "the next comes with the next part")
	sim.state.story.began["3"] = main.clock.now()
	check(ShoreLetters.at_home(sim) == "part_3", "as it does")


func case_an_older_home() -> void:
	await begins("long_sand", 3, func(state: Dictionary) -> void:
		state.story.erase("letters_at")
		state.places = {"long_sand": {"spots": [], "visits": 3, "refills_utc": state.last_seen_utc + 9000.0}, "river_mouth": {"spots": [], "visits": 3, "refills_utc": state.last_seen_utc + 9000.0}}
		state.tides.merge({"letters": 1, "last_utc": {"bottle": state.last_seen_utc - 86400.0}, "seen_utc": {"bottle": state.last_seen_utc - 86400.0}}, true))
	check(not ShoreLetters.lies_on(sim, "long_sand") and ShoreLetters.lies_on(sim, "river_mouth"), "one was read, so one shore has had its own")
	check(ShoreLetters.at_home(sim) == "", "parts that had begun send nothing")
	var now: float = main.clock.now()
	check(not Tides._next_letter(sim, now) and Tides._next_letter(sim, now + 4.0 * 86400.0), "and the tide brings one every few days")
	sim.state.tides.letters = 18
	check(not ShoreLetters.lies_on(sim, "river_mouth"), "until there are no more")
