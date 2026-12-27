extends "res://tests/undo_play_test.gd"
## A touch never picks, moves or uses something up by itself: it lays out what can be done, the likeliest first, and
## nothing has happened until one is chosen. By touch in the real game. See play/arrange.gd, `ask`.


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["a_ripe_plant_asks", "all_of_them_with_one_button", "a_plant_moves_with_two_touches", "a_plant_can_be_left_after_all",
				"dug_up_and_undone", "a_young_player_only_picks", "a_dish_on_the_table_asks", "flowers_that_stand_somewhere_ask"]))


func ripe(places: Array, items := []) -> Dictionary:
	var s := garden(items, places.map(func(t: Vector2i) -> Array: return ["taro", t.x, t.y, 1]))
	for plant: Dictionary in s.home.plants:
		plant.merge({"stage": int(main.content.rules.growth_stages), "stage_ready_utc": null, "gift_ready_utc": GameClock.time() - 5.0}, true)
	return s


func kinds() -> Array:
	return main.arrange.tokens.map(func(t: Dictionary) -> String: return t.kind)


func leaves() -> int:
	return int(sim.state.bag.gifts.get("taro", 0))


func case_a_ripe_plant_asks() -> void:
	await open_home(ripe([Vector2i(2, 2)]))
	var plant: Dictionary = sim.state.home.plants[0]
	var had := leaves()
	await tap_at(await spot(int(plant.uid)))
	var at := await wait_for_token("pick")
	check(kinds() == ["pick", "move", "dig", "uses"], "picking first, then moving, digging up and what it is good for: %s" % [kinds()])
	await wait(2.0)
	await picture("asks_home")
	check(leaves() == had and sim.has_gift(plant, main.clock.now()), "nothing is picked by the touch")
	await tap_at(ground(Vector2i(5, 4)))
	await wait(1.0)
	check(main.arrange._out == 0.0 and leaves() == had, "a touch elsewhere leaves it as it is")
	await tap_at(await spot(int(plant.uid)))
	at = await wait_for_token("pick")
	await tap_at(at)
	await until(func() -> bool: return leaves() > had, "Pick picks it", 12.0)
	await tap_at(await wait_for_token("back"))
	await wait(0.4)
	check(leaves() == had and sim.has_gift(plant, main.clock.now()), "and that can be put back")


func case_all_of_them_with_one_button() -> void:
	await open_home(ripe([Vector2i(1, 2), Vector2i(3, 2), Vector2i(5, 2), Vector2i(2, 4)]))
	await tap_at(await spot(int(sim.state.home.plants[1].uid)))
	var at := await wait_for_token("all")
	check(kinds() == ["pick", "all", "move", "dig", "uses"], "all of them is second: %s" % [kinds()])
	await picture("asks_all")
	await tap_at(at)
	await until(func() -> bool: return not sim.state.home.plants.any(func(p: Dictionary) -> bool: return sim.has_gift(p, main.clock.now())), "two touches pick the whole garden", 60.0)


func case_a_plant_moves_with_two_touches() -> void:
	await open_home(ripe([Vector2i(2, 2)]))
	var plant: Dictionary = sim.state.home.plants[0]
	await tap_at(await spot(int(plant.uid)))
	await tap_at(await wait_for_token("move"))
	await wait_for_token("stay")
	await picture("asks_move")
	check(main.hud.toast_text() == main.words.hints.move_to, "it says what comes next")
	await tap_at(ground(Vector2i(5, 4)))
	await wait(1.0)
	check(Sim.tile_of(plant) == Vector2i(5, 4) and sim.has_gift(plant, main.clock.now()), "it stands where the second touch was, as it was")
	check(token("dig").size() > 0, "and can still be changed")
	await tap_at(await wait_for_token("back"))
	await wait(0.6)
	check(Sim.tile_of(plant) == Vector2i(2, 2), "Undo has it back")


func case_a_plant_can_be_left_after_all() -> void:
	await open_home(ripe([Vector2i(2, 2)], [["bench", 3, 4]]))
	var plant: Dictionary = sim.state.home.plants[0]
	await tap_at(await spot(int(plant.uid)))
	await tap_at(await wait_for_token("move"))
	await wait_for_token("stay")
	await tap_at(on_screen(main.home.things[int(thing("bench").uid)].global_position + Vector3(0, 0.3, 0)))
	await wait(0.4)
	check(Sim.tile_of(plant) == Vector2i(2, 2) and main.hud.toast_text() == main.words.hints.move_not and main.person.action == "", "not where something stands, and it says so")
	await tap_at(await wait_for_token("stay"))
	await wait(1.0)
	check(main.arrange._out == 0.0 and Sim.tile_of(plant) == Vector2i(2, 2), "Leave it ends it")
	await tap_at(ground(Vector2i(5, 2)))
	await wait(1.0)
	check(Sim.tile_of(plant) == Vector2i(2, 2), "and the next touch is only a walk")


func case_dug_up_and_undone() -> void:
	await open_home(ripe([Vector2i(2, 2)]))
	var plant: Dictionary = sim.state.home.plants[0]
	await tap_at(await spot(int(plant.uid)))
	await tap_at(await wait_for_token("dig"))
	await wait(0.4)
	check(sim.state.home.plants.is_empty() and MakeSpace.potted(sim, "taro") == 1, "it is in the satchel")
	await tap_at(await wait_for_token("back"))
	await wait(0.4)
	check(MakeSpace.potted(sim, "taro") == 0 and sim.has_gift(sim.plant_at(Vector2i(2, 2)), main.clock.now()), "and back again, still with its leaves")


func case_a_young_player_only_picks() -> void:
	var s := ripe([Vector2i(2, 2)])
	s.visit.number = 1
	s.steps_seen.erase("made")
	await open_home(s)
	var had := leaves()
	await tap_at(await spot(int(sim.state.home.plants[0].uid)))
	var at := await wait_for_token("pick")
	check(kinds() == ["pick"], "on the first visit there is only that: %s" % [kinds()])
	await tap_at(at)
	await until(func() -> bool: return leaves() > had, "and it works", 12.0)


func case_a_dish_on_the_table_asks() -> void:
	await open_home(garden([["table", 2, 2]], []))
	Kitchen.give_bowl(sim, "pot_luck")
	var dish := "pot_luck"
	var table := thing("table")
	Shelf.set_at(sim, table, 0, "dish", dish)
	main.home.refresh()
	await wait(0.5)
	var plate := func() -> Vector2: return on_screen(main.home.things[int(table.uid)].global_transform * (Shelf.places(table)[0] as Vector3) + Vector3(0, 0.1, 0))
	await tap_at(plate.call())
	await wait_for_token("eat")
	await picture("asks_table")
	check(kinds().slice(0, 2) == ["eat", "take"] and not Shelf.at(table, 0).is_empty() and not main.cooking.is_eating(), "it is still there: %s" % [kinds()])
	await tap_at(await wait_for_token("take"))
	await until(func() -> bool: return Kitchen.bowls(sim, dish) == 1 and Shelf.at(table, 0).is_empty(), "Take off keeps it", 10.0)
	Shelf.set_at(sim, table, 0, "dish", dish)
	main.home.refresh()
	await wait(1.0)
	await tap_at(plate.call())
	await tap_at(await wait_for_token("eat"))
	await until(main.cooking.is_eating, "Eat eats it", 10.0)


func case_flowers_that_stand_somewhere_ask() -> void:
	await open_home(garden([["clay_vase", 2, 2], ["flower_stand", 5, 2]], []))
	thing("clay_vase").look = {"flower": "pigface"}
	thing("flower_stand").look = {"flowers": ["pigface", "", "", "", ""]}
	sim.state.bag.gifts = {}
	main.home.refresh()
	await wait(0.5)
	for id: String in ["clay_vase", "flower_stand"]:
		var had := int(sim.state.bag.gifts.get("pigface", 0))
		await tap_at(await spot(int(thing(id).uid)))
		var at := await wait_for_token("take")
		await wait(1.0)
		check(int(sim.state.bag.gifts.get("pigface", 0)) == had, "%s keeps its flower" % id)
		await tap_at(at)
		await until(func() -> bool: return int(sim.state.bag.gifts.get("pigface", 0)) == had + 1, "until it is taken off", 10.0)
