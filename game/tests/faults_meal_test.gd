extends "res://tests/gaps_test.gd"
## What eating brings: the bowl over the satchel, what it says, somebody for the crumbs, and the find after a stew.


func _init() -> void:
	if OS.get_environment("ONLY") == "":  # The file this goes on from has asked for its own.
		OS.set_environment("ONLY", ",".join(["the_bowl_says_what_the_meal_does", "names_stay_clear_of_each_other", "crumbs_bring_somebody", "a_picked_find_thanks_the_stew"]))


func with_dish(state: Dictionary, dish: String) -> Dictionary:
	state.kitchen = {"dishes": {dish: 2}, "recipes_utc": {dish: GameClock.time() - 100.0}, "fed_until_utc": null, "hot_until_utc": null}
	return state


func who_is_here() -> int:
	var home: Critters = main.wildlife.at_home
	return (home.ones + home._coming + home._due).size() if home else 0


func eat(dish: String) -> void:
	main.cooking.eat(dish)
	await until(func() -> bool: return Kitchen.is_fed(sim, main.clock.now()) and not main.cooking.is_eating(), "%s is eaten" % dish, 30.0)
	if Cooking.is_drink(dish):  # That stays in the hand, and says what it does after the first sip.
		await wait(3.0)


func case_the_bowl_says_what_the_meal_does() -> void:
	await open_home(with_dish(garden([["bench", 5, 3]], []), "ginger_tea"))
	sim.mark_seen("ate")
	check(not main.hud.meal.visible, "no bowl before a meal")
	await eat("ginger_tea")
	check("warm" in main.hud.toast_text(), "the first of a kind says what it does: %s" % main.hud.toast_text())
	await until(func() -> bool: return main.hud.meal.modulate.a >= 1.0, "the bowl is there", 10.0)
	main.hud.hush()
	await tap_at(main.hud.meal.position + main.hud.meal.size * 0.5)
	await wait(0.3)
	check(main.hud.toast_text().begins_with("Ginger tea. It keeps you warm"), "a touch says it again: %s" % main.hud.toast_text())
	check(not main.hud.cloth.open, "and doesn't open the satchel")
	Kitchen.eaten(sim, main.clock.now(), "cliff_salad")
	await tap_at(main.hud.meal.position + main.hud.meal.size * 0.5)
	await wait(0.3)
	check("grows much faster" in main.hud.toast_text() and "still warmth" in main.hud.toast_text(), "both are told: %s" % main.hud.toast_text())
	sim.state.kitchen.fed_until_utc = main.clock.now() - 1.0
	await until(func() -> bool: return not main.hud.meal.visible, "and it goes by itself", 10.0)


## With names switched on, "Satchel" lay across the bowl (a tester's picture, 30 December).
func case_names_stay_clear_of_each_other() -> void:
	await open_home(with_dish(Homes.full(main.content), "ginger_tea"))
	for seen: String in ["ate", "shore", "drew_ground"]:
		sim.mark_seen(seen)
	Kitchen.eaten(sim, main.clock.now(), "ginger_tea")
	main.hud.labels_on = true
	var was := [main.text_size(), main.hud.left_hand]
	for left: bool in [false, true]:
		for words: float in [Paper.SIZES[0], 1.0, Paper.SIZES[-1]]:
			main.hud.left_hand = left
			main.hud._layout()
			Paper.text = words
			main.hud.resize_words()
			await until(func() -> bool: return main.hud.meal.modulate.a >= 1.0 and main.hud.label_rect("Build").has_area(), "both are there", 20.0)
			main.hud.hush()
			await wait(0.6)
			var lies := {"Satchel": main.hud.label_rect("Satchel"), "Build": main.hud.label_rect("Build"), "the bowl": Rect2(main.hud.meal.position, main.hud.meal.size).grow(-4),
				"the button": Rect2(main.build.middle() - Vector2.ONE * 24.0, Vector2.ONE * 48.0), "the satchel": Rect2(main.hud.satchel.position, main.hud.satchel.size).grow(-10)}
			for one: String in lies:
				check(Rect2(0, 0, 390, 844).encloses(lies[one]), "%s is on the screen, words %.2f: %s" % [one, words, lies[one]])
				for other: String in lies:
					check(one >= other or not lies[one].intersects(lies[other]), "%s and %s are apart, words %.2f, left hand %s: %s, %s" % [one, other, words, left, lies[one], lies[other]])
			await picture("names_%.0f_%s" % [words * 100.0, "left" if left else "right"])
	main.hud.labels_on = false
	main.hud.left_hand = was[1]
	Paper.text = was[0]
	main.hud.resize_words()
	main.hud._layout()


func case_crumbs_bring_somebody() -> void:
	await open_home(with_dish(garden([["bench", 5, 3]], []), "berry_cakes"))
	sim.mark_seen("water")
	sim.mark_seen("ate")
	await wait(3.0)
	var before := who_is_here()
	await eat("berry_cakes")
	await wait(2.0)
	check(who_is_here() == before + 1, "one more has come: %d, then %d" % [before, who_is_here()])
	await eat("berry_cakes")
	await wait(2.0)
	check(who_is_here() <= before + 1, "a second cake brings nobody else")


func case_a_picked_find_thanks_the_stew() -> void:
	await open_home(with_dish(garden([], []), "shore_stew"))
	Kitchen.eaten(sim, main.clock.now(), "shore_stew")
	main.ashore.go_down()
	await until(func() -> bool: return main.shore != null and main.mode == main.Mode.SHORE, "ashore", 40.0)
	await wait(2.0)
	var spots: Array = sim.state.places[main.shore.place].spots
	var index := spots.find_custom(func(s: Dictionary) -> bool: return s.get("stew") == true)
	check(index >= 0, "a find for the stew lies there")
	if index >= 0:
		main.ashore._take(main.shore, index)
		await wait(1.0)
		check("stew" in main.hud._got.text, "it says why: %s" % main.hud._got.text)
