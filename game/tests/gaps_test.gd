extends "res://tests/undo_play_test.gd"
## Small promises that nobody had reported missing: picking can be taken back, a dish can be found and made again, the light
## is said to bring other animals and is offered from their page, a find says what it's for, and a favourite crab comes first.


func _init() -> void:
	if OS.get_environment("ONLY").get_slice_count(",") != 1 or OS.get_environment("ONLY") == "":  # The file this goes on from has asked for its own.
		OS.set_environment("ONLY", ",".join(["rules_of_putting_back", "a_cross_goes_back_too", "picked_and_put_back_by_touch", "the_rest_beside_put_back", "recipes", "the_light_brings_others", "what_a_find_is_for", "favourites_and_how_to_move", "the_home_is_kept"]))


func ripe(places: Array, id := "taro") -> Dictionary:
	var s := garden([], places.map(func(t: Vector2i) -> Array: return [id, t.x, t.y, 1]))
	for plant: Dictionary in s.home.plants:
		plant.merge({"stage": main.content.rules.growth_stages, "stage_ready_utc": null, "gift_ready_utc": GameClock.time() - 500.0}, true)
	return s


func case_rules_of_putting_back() -> void:
	await open_home(ripe([Vector2i(1, 2)], "sea_daisy"))
	var now: float = main.clock.now()
	var plant: Dictionary = sim.state.home.plants[0]
	var bag := str([sim.state.bag.gifts, sim.state.bag.seeds])
	var was: float = plant.gift_ready_utc
	var got := sim.pick(plant, now)
	check(not sim.has_gift(plant, now) and Growing.unpick(sim, plant, got), "it goes back")
	check(str([sim.state.bag.gifts, sim.state.bag.seeds]) == bag and plant.gift_ready_utc == was and sim.has_gift(plant, now), "and everything is as it was")
	check(not Growing.unpick(sim, plant, got), "once")
	got = sim.pick(plant, now)
	sim.state.bag.gifts.clear()
	bag = str([sim.state.bag.gifts, sim.state.bag.seeds])
	check(not Growing.unpick(sim, plant, got) and str([sim.state.bag.gifts, sim.state.bag.seeds]) == bag and not sim.has_gift(plant, now), "what has been used can't go back, and then nothing does")


func case_a_cross_goes_back_too() -> void:
	await open_home(ripe([Vector2i(1, 2), Vector2i(2, 2)], "pigface"))
	var now: float = main.clock.now()
	sim.state.home.plants[1].id = "sea_daisy"
	sim.state.crosses = {"coral_daisy": now - 50.0}
	var plant: Dictionary = sim.state.home.plants[0]
	var got := sim.pick(plant, now)
	check(got.crossed == "coral_daisy" and int(sim.state.bag.seeds.coral_daisy) == 1, "the bloom is picked")
	check(Growing.unpick(sim, plant, got) and not sim.state.bag.seeds.has("coral_daisy") and Crosses.on(sim, plant, now) == "coral_daisy", "and is open again")


func case_picked_and_put_back_by_touch() -> void:
	await open_home(ripe([Vector2i(3, 2)]))
	var plant: Dictionary = sim.state.home.plants[0]
	await hold_at(await spot(int(plant.uid)))
	await touch_button("pick")
	await until(func() -> bool: return not sim.has_gift(plant, main.clock.now()), "Pick picks it", 15.0)
	var at := await wait_for_token("back")
	check(main.arrange._says(token("back")) == "Undo" and token("dig").is_empty(), "it can be put back, and isn't dug up by mistake")
	await picture("put_back")
	await tap_at(at)
	await wait(0.5)
	check(sim.has_gift(plant, main.clock.now()) and not sim.state.bag.gifts.has("taro"), "it is on the plant again")
	await wait(1.0)
	check(token("back").is_empty(), "and the button has gone")


func case_the_rest_beside_put_back() -> void:
	await open_home(ripe([Vector2i(1, 2), Vector2i(3, 2), Vector2i(5, 2), Vector2i(3, 4)]))
	var plant: Dictionary = sim.state.home.plants[1]
	await hold_at(await spot(int(plant.uid)))
	await touch_button("pick")
	await until(func() -> bool: return not sim.has_gift(plant, main.clock.now()), "Pick picks it", 15.0)
	await wait_for_token("back")
	check(not token("rest").is_empty(), "the rest are still offered beside it")
	await tap_at(await wait_for_token("rest"))
	await until(func() -> bool: return int(sim.state.bag.gifts.get("taro", 0)) >= 4, "and then all are picked", 60.0)
	await wait(1.0)
	check(token("back").is_empty(), "which was asked for, so nothing offers to put it back")


func button(says: String) -> Button:
	for b: Node in main.crabs.book.find_children("*", "Button", true, false):
		if b.text == says and not b.is_queued_for_deletion():
			return b
	return null


func press(says: String) -> void:
	var b := button(says)
	check(b != null, "there is a button: " + says)
	if b:
		b.pressed.emit()
		await wait(0.3)


func case_recipes() -> void:
	var s := garden([["fire_ring", 3, 2]], [])
	s.kitchen = {"dishes": {}, "recipes_utc": {}, "fed_until_utc": null, "hot_until_utc": null}
	await open_home(s)
	check(not main.satchel.shelf().any(func(b: Array) -> bool: return b[0] == "recipes"), "no recipes before anything is cooked")
	var now: float = main.clock.now()
	for id: String in Kitchen.dishes():
		sim.state.kitchen.recipes_utc[id] = now - 100.0
	sim.state.kitchen.recipes_utc.roast_taro = now - 5.0
	sim.state.kitchen.recipes_utc["from_a_newer_build"] = now
	main.satchel.open_shelf("recipes")
	await wait(1.5)
	check(main.crabs.book is RecipePage and Kitchen.known(sim).size() == Kitchen.dishes().size() and Kitchen.known(sim)[0] == "roast_taro", "all of them, the newest first")
	for dish: String in Kitchen.known(sim):
		main.crabs.book.show_one(dish)
		check(main.cooking.why_not(dish) != "" and button("Cook it") == null and button("Bake it") == null, "%s: nothing to make it with, and it says so" % dish)
	sim.state.bag.gifts = {"taro": 2}
	main.crabs.book.show_one("taro_loaf")
	check(main.cooking.why_not("taro_loaf") == main.words.recipes.needs_oven, "a loaf needs an oven")
	main.crabs.book.show_one("roast_taro")
	await picture("recipe")
	await press("Cook it")
	await until(func() -> bool: return Kitchen.bowls(sim, "roast_taro") > 0, "it is cooked again, on a fire that was out", 40.0)
	check(int(sim.state.bag.gifts.get("taro", 0)) == 1, "from one root")


func case_the_light_brings_others() -> void:
	await open_home(garden([], []))
	main.light_override = "night"
	main.wildlife.open_page()
	await wait(0.5)
	var by_day := Wildlife.all().keys().filter(func(id: String) -> bool: return AnimalBook._lights(Wildlife.all()[id]).keys() == ["day"])
	check(not by_day.is_empty(), "somebody is only about by day")
	main.crabs.book.show_kind(by_day[0])
	await picture("light")
	await press("Make it daytime")
	check(main.light_now() == "day", "it is day")
	main.wildlife.open_page()
	await wait(0.3)
	main.crabs.book.show_kind(by_day[0])
	check(["Make it daytime", "Make it evening", "Make it night", "Make it first light"].all(func(t: String) -> bool: return button(t) == null), "then nothing is offered")
	main.crabs.close_book()
	check("animals" in main.words.lights.other, "Settings says that others are about")


func case_what_a_find_is_for() -> void:
	await open_home(garden([], []))
	sim.state.steps_seen = sim.state.steps_seen.filter(func(t: String) -> bool: return t not in ["fire_lit", "cooked", "tokens"])
	check(UsesOf.of(sim, "taro").is_empty() and UsesOf.line(sim, main.words, "taro", "Biscuit") == main.words.hints.present % "Biscuit", "nothing they haven't come across is told")
	sim.mark_seen("cooked")
	sim.mark_seen("tokens")
	check(UsesOf.of(sim, "taro") == ["cook", "colour"] and UsesOf.of(sim, "sea_daisy") == ["colour"], "then what it is for")
	sim.state.home.items.append_array([{"id": "feeder"}, {"id": "potters_wheel"}])
	check(UsesOf.of(sim, "taro") == ["cook", "feed", "colour", "glaze"], "all of it")
	check(UsesOf.line(sim, main.words, "taro", "Biscuit").length() < 160, "in one line: " + UsesOf.line(sim, main.words, "taro", "Biscuit"))
	sim.state.home.items.clear()


func case_favourites_and_how_to_move() -> void:
	var s := garden([], [])
	s.crabs = Homes.full(main.content).crabs.duplicate(true)
	await open_home(s)
	var mine: Array = sim.crabs.mine()
	check(mine.size() > 2, "several crabs live here")
	var last: Dictionary = mine[-1]
	last.out = false
	last.name = "Zed"
	main.crabs.open_book("mine")
	await wait(0.3)
	main.crabs.book.show_crab(int(last.uid))
	await press("Make it a favourite")
	check(button("No longer a favourite") != null, "it can be taken back")
	main.crabs.book.show_mine()
	await wait(0.3)
	await picture("favourites")
	var first: Array = main.crabs.book._slides.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return "\n" in l.text)
	check(not first.is_empty() and first[0].text.begins_with("Zed"), "it comes first though it rests")
	last.favourite = "rude"
	check(not CrabBook.is_favourite(last), "a damaged mark is no mark")
	last.erase("favourite")
	main.crabs.close_book()
	main.choices._on_settings("moving")
	await wait(0.5)
	check(is_instance_valid(main.hud._reading), "the page on how to move opens")
	await picture("moving")
	main.hud.close()


func case_the_home_is_kept() -> void:
	var s := garden([], [])
	s.steps_seen = s.steps_seen.filter(func(t: String) -> bool: return not t.begins_with("told:home"))
	await open_home(s)
	check(not sim.seen("told:home_kept"), "an empty garden isn't spoken of")
	s = ripe(range(9).map(func(i: int) -> Vector2i: return Vector2i(i % 5, 1 + i / 5)))
	s.steps_seen = s.steps_seen.filter(func(t: String) -> bool: return not t.begins_with("told:home"))
	await open_home(s)
	await until(func() -> bool: return sim.seen("told:home_kept"), "with something to lose, it is", 5.0)
	check(main.words.nipper.home_kept in main.nipper._small_news and not sim.seen("told:home_copies"), "as small news, and iCloud only where it is there")
