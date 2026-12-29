extends "res://tests/undo_play_test.gd"
## A touch never picks, moves or uses something up by itself. On a plant it only walks there, and holding it lays out what can
## be done, the likeliest first. Nothing has happened until one is chosen. By touch in the real game. See play/arrange.gd, `held`.


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["a_ripe_plant_asks", "all_of_them_with_one_button", "a_plant_is_carried", "a_house_lets_in_or_opens_its_buttons", "a_pot_is_held_for_its_plant",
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
	sim.state.steps_seen.erase(Arrange.HELD)
	var plant: Dictionary = sim.state.home.plants[0]
	var had := leaves()
	await tap_at(await spot(int(plant.uid)))
	await wait(0.3)
	check(main._does().values() == [main.words.hints.hold_both], "its name says that it can be held: %s" % [main._does()])
	await until(func() -> bool: return not main.walker.is_walking(), "they walk over", 12.0)
	var gap: Vector2i = (main.walker.tile - Vector2i(2, 2)).abs()
	check(maxi(gap.x, gap.y) == 1, "and stand beside it: %s" % main.walker.tile)
	check(main.arrange.tokens.is_empty() and leaves() == had, "with no buttons, and nothing picked")
	await hold_at(await spot(int(plant.uid)))
	var at := await wait_for_token("pick")
	check(kinds() == ["pick", "dig"], "held, picking is first and then digging up: %s" % [kinds()])
	check(Sim.tile_of(plant) == Vector2i(2, 2) and not main.hands.busy(), "and it stands where it stood")
	await wait(20.0)
	await picture("asks_home")
	check(kinds() == ["pick", "dig"] and main.arrange._out == 1.0, "they stay for as long as it takes")
	check(leaves() == had and sim.has_gift(plant, main.clock.now()), "nothing is picked by holding")
	await tap_at(ground(Vector2i(5, 4)))
	await wait(1.0)
	check(main.arrange._out == 0.0 and leaves() == had, "a touch elsewhere leaves it as it is")
	await tap_at(await spot(int(plant.uid)))
	await wait(0.3)
	check(main._does().is_empty(), "and by now they know how")
	await hold_at(await spot(int(plant.uid)))
	at = await wait_for_token("pick")
	await tap_at(at)
	await until(func() -> bool: return leaves() > had, "Pick picks it", 12.0)
	await tap_at(await wait_for_token("back"))
	await wait(0.4)
	check(leaves() == had and sim.has_gift(plant, main.clock.now()), "and that can be put back")


func case_all_of_them_with_one_button() -> void:
	await open_home(ripe([Vector2i(1, 2), Vector2i(3, 2), Vector2i(5, 2), Vector2i(2, 4)]))
	await hold_at(await spot(int(sim.state.home.plants[1].uid)))
	var at := await wait_for_token("all")
	check(kinds() == ["pick", "all", "dig"], "all of them is second: %s" % [kinds()])
	await picture("asks_all")
	await tap_at(at)
	await until(func() -> bool: return not sim.state.home.plants.any(func(p: Dictionary) -> bool: return sim.has_gift(p, main.clock.now())), "two touches pick the whole garden", 60.0)


func case_a_plant_is_carried() -> void:
	await open_home(ripe([Vector2i(2, 2)]))
	var plant: Dictionary = sim.state.home.plants[0]
	var at := await spot(int(plant.uid))
	touch(at, true)
	await until(main.hands.busy, "holding lifts it", 3.0)
	await carry(at, at + Vector2(90, 60))
	touch(at + Vector2(90, 60), false)
	await wait(1.0)
	check(Sim.tile_of(plant) != Vector2i(2, 2) and sim.has_gift(plant, main.clock.now()), "carried off, it stands somewhere else, as it was")
	check(kinds() == ["back"], "with nothing beside it but Undo: %s" % [kinds()])
	await tap_at(await wait_for_token("back"))
	await wait(0.6)
	check(Sim.tile_of(plant) == Vector2i(2, 2), "which has it back")


func case_a_house_lets_in_or_opens_its_buttons() -> void:
	await open_home(garden([["hut", 2, 2]], []))
	var uid := int(thing("hut").uid)
	await hold_at(await spot(uid))
	await wait_for_token("turn")
	check("stow" in kinds() and not main.rooms.on(), "held, its buttons come and nobody goes in: %s" % [kinds()])
	await wait(20.0)
	check("stow" in kinds() and main.arrange._out == 1.0, "and they stay")
	await picture("asks_house")
	await tap_at(await spot(uid))
	await until(func() -> bool: return main.rooms.on() or main.stories.inside >= 0, "a touch goes in", 20.0)
	check(main.arrange.tokens.is_empty(), "with no buttons on the way")


func case_a_pot_is_held_for_its_plant() -> void:
	var s := ripe([Vector2i(2, 2)], [["pot", 2, 2]])
	await open_home(s)
	await hold_at(on_screen(main.home.things[int(thing("pot").uid)].global_position + Vector3(0, 0.08, 0)))
	await wait_for_token("pick")
	check(kinds()[0] == "pick", "what grows in a pot can be picked with a finger on the pot: %s" % [kinds()])


func case_dug_up_and_undone() -> void:
	await open_home(ripe([Vector2i(2, 2)]))
	var plant: Dictionary = sim.state.home.plants[0]
	await hold_at(await spot(int(plant.uid)))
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
	await hold_at(await spot(int(sim.state.home.plants[0].uid)))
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
