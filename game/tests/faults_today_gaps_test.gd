extends "res://tests/gaps_test.gd"
## Faults around putting back what was picked, the recipes, and the pages that came with them.


func _init() -> void:
	if OS.get_environment("ONLY").get_slice_count(",") != 1 or OS.get_environment("ONLY") == "":  # The file this goes on from has asked for its own.
		OS.set_environment("ONLY", ",".join(["two_quick_touches_on_put_back", "a_recipe_keeps_to_what_is_in_it", "names_fit_in_the_recipes", "no_word_about_copies_already_kept"]))


class Cloud extends Node:
	func ask(_what: String, _with := {}) -> bool:
		return true


func with_dishes(state: Dictionary, made: Array) -> Dictionary:
	state.kitchen = {"dishes": {}, "recipes_utc": {}, "fed_until_utc": null, "hot_until_utc": null}
	for id: String in made:
		state.kitchen.recipes_utc[id] = GameClock.time() - 100.0
	return state


func case_two_quick_touches_on_put_back() -> void:
	var s := ripe([Vector2i(3, 2)])
	await open_home(s)
	var plant: Dictionary = sim.state.home.plants[0]
	await hold_at(await spot(int(plant.uid)))
	await touch_button("pick")
	await until(func() -> bool: return not sim.has_gift(plant, main.clock.now()), "Pick picks it", 15.0)
	var at := await wait_for_token("back")
	# What was moved a while ago, as Arrange.moved leaves it.
	main.arrange._undo = [{"uid": int(plant.uid), "tile": Vector2i(1, 3), "turn": 0, "id": plant.id}]
	main.arrange._undo_of = -1
	for i in 2:
		touch(at, true)
		await process_frame
		touch(at, false)
		await process_frame
	await wait(0.5)
	check(sim.has_gift(plant, main.clock.now()), "it is put back")
	check(Sim.tile_of(plant) == Vector2i(3, 2), "and the second touch does nothing to where it stands: %s" % [plant.tile])


func case_a_recipe_keeps_to_what_is_in_it() -> void:
	await open_home(with_dishes(garden([["fire_ring", 5, 3]], []), ["shore_stew"]))
	sim.state.bag.gifts = {"taro": 1, "sea_spinach": 1}
	check(main.cooking.why_not("shore_stew") == "", "it can be made")
	main.cooking.again("shore_stew")
	await process_frame
	check(main.walker.is_walking(), "there is a way to go")
	sim.give_gift("sea_spinach")  # To the crab, out of the satchel, on the way.
	await wait(8.0)
	check(int(sim.state.bag.gifts.get("taro", 0)) == 1 and Kitchen.bowls(sim, "roast_taro") == 0, "nothing else is made of what is left: %s" % [sim.state.kitchen.dishes])


func case_names_fit_in_the_recipes() -> void:
	await open_home(with_dishes(garden([], []), Kitchen.dishes().keys().filter(func(id: String) -> bool: return id != "honey")))
	var was := Paper.text
	for size: float in Paper.SIZES:
		Paper.text = size
		main.satchel.open_shelf("recipes")
		await wait(0.3)
		for b: Button in main.crabs.book._slides.find_children("*", "Button", true, false):
			for l: Label in b.find_children("*", "Label", true, false):
				var wide := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
				check(wide <= b.size.x + 6.0, "%s fits at %s: %d of %d" % [l.text, size, wide, b.size.x])
		check(main.crabs.book._slides.get_child(0).size.x <= 355.0, "and nothing is pushed off at %s: %d" % [size, main.crabs.book._slides.get_child(0).size.x])
		main.crabs.close_book()
	Paper.text = was


func case_no_word_about_copies_already_kept() -> void:
	await open_home(garden([], []))
	var was: Node = main.backup.apple
	var cloud := Cloud.new()
	main.backup.apple = cloud
	main.nipper.sometime(main.words.nipper.home_copies)
	main.backup.switch()
	check(main.words.nipper.home_copies not in main.nipper._small_news, "whoever has switched it on isn't told to: a touch there would switch it off")
	main.backup.switch()
	main.backup.apple = was
	cloud.free()
