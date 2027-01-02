extends "res://tests/faults_arranging_test.gd"
## Plants dug up by touch: the spade beside one that wants nothing, into the satchel or off to somewhere else, and out
## again onto garden boards, exactly as it was.


func home_with(plants: Array, items := [], stored := []) -> Dictionary:
	var s := garden(items, plants, stored)
	s.steps_seen.erase("dug")
	return s


func touch_plant(id: String) -> void:
	main.arrange.clear()
	await tap_at(await spot(int(thing(id).uid)))


func hold_plant(id: String) -> void:
	main.arrange.clear()
	await hold_at(await spot(int(thing(id).uid)))


func name_over(text: String) -> bool:
	return main.hud.label_rect(text).has_area()


func case_a_touched_plant_says_what_it_is() -> void:
	await open_home(home_with([["taro", 2, 2, 0], ["banana", 5, 2, 0]]))
	thing("banana").cared_this_stage = false
	check(not name_over("Taro") and not name_over("Banana"), "nothing is named until it is touched")
	await hold_plant("taro")
	await wait_for_token("dig")
	check(name_over("Taro"), "a held seedling has its name over it")
	var spade: Vector2 = token("dig").at
	var r: float = main.arrange.radius()
	check(not main.hud.label_rect("Taro").intersects(Rect2(spade - Vector2(r, r), Vector2(r, r) * 2.0)), "and the spade isn't over the name")
	await tap_at(main.hud.label_rect("Taro").get_center())
	await wait(0.5)
	check(main.mode == main.Mode.HOME, "a touch on the name goes nowhere")
	await touch_plant("banana")
	await wait(0.2)
	check(name_over("Banana") and not name_over("Taro"), "then the next one, thirsty or not")
	await wait(Hands.WARM + 1.0)
	check(not name_over("Banana"), "and it goes by itself")


func case_a_touched_plant_goes_into_the_satchel_and_comes_out_the_same() -> void:
	await open_home(home_with([["taro", 2, 2, 1]], [["boards", 6, 2]]))
	var left: float = thing("taro").stage_ready_utc - main.clock.now()
	await hold_plant("taro")
	var at := await wait_for_token("dig")
	check(main.arrange._named(), "the first time it says what it does")
	await tap_at(at)
	check(sim.state.home.plants.is_empty() and MakeSpace.potted(sim, "taro") == 1, "the taro is in the satchel")
	check("satchel" in main.hud.toast_text() and "taro" in main.hud.toast_text(), "and it says so: %s" % main.hud.toast_text())
	await wait(1.0)
	check(main.arrange.tokens.map(func(t: Dictionary) -> String: return t.kind) == ["back"], "only Undo lies where it was")
	await pick_from_cloth("potted", "taro")
	await carry_to(Vector2i(6, 2))
	await let_go()
	var plant := sim.plant_at(Vector2i(6, 2))
	check(plant.get("id") == "taro" and int(plant.stage) == 1, "it stands on the boards, as large as it was")
	check(absf(plant.stage_ready_utc - main.clock.now() - left) < 30.0, "with as long to go as before")


func case_the_spade_pulled_away_carries_the_plant() -> void:
	await open_home(home_with([["taro", 2, 2, 1]]))
	await hold_plant("taro")
	var at := await wait_for_token("dig")
	touch(at, true)
	await process_frame
	await carry(at, at + Vector2(0, -40))
	check(main.hands.busy() and main.hands.carrying.id == "taro", "the taro is in the hand")
	await carry_to(Vector2i(4, 3))
	await let_go()
	await wait(0.6)
	check(sim.plant_at(Vector2i(4, 3)).get("id") == "taro" and sim.state.home.plants.size() == 1, "and stands somewhere else")
	check(sim.seen("dug"), "whoever has moved one knows how")


func case_a_thirsty_plant_is_watered_first() -> void:
	var s := home_with([["taro", 2, 2, 1]])
	s.home.plants[0].cared_this_stage = false
	await open_home(s)
	await touch_plant("taro")
	await until(func() -> bool: return thing("taro").cared_this_stage, "a touch waters it", 12.0)
	await hold_plant("taro")
	await wait_for_token("dig")
	check(sim.state.home.plants.size() == 1, "and then it can be dug up, with nothing else to water")
	var more := home_with([["taro", 2, 2, 1], ["taro", 4, 2, 1]])
	for p: Dictionary in more.home.plants:
		p.cared_this_stage = false
	await open_home(more)
	await touch_plant("taro")
	await until(func() -> bool: return thing("taro").cared_this_stage, "a touch waters one of two", 12.0)
	await wait(0.6)
	check(token("dig").is_empty(), "and nothing lies in the way of watering the next")
	await hold_plant("taro")
	await wait_for_token("dig")


func case_a_plant_that_bears_fruit_can_go_and_come_back() -> void:
	var s := home_with([["taro", 2, 2, 3]])
	s.home.plants[0].stage = int(sim.content.rules.growth_stages)
	s.home.plants[0].stage_ready_utc = null
	s.home.plants[0].gift_ready_utc = GameClock.time() + 5000.0
	await open_home(s)
	await hold_plant("taro")
	await tap_at(await wait_for_token("dig"))
	await wait(1.0)
	await pick_from_cloth("potted", "taro")
	await carry_to(Vector2i(1, 3))
	await let_go()
	check(sim.is_grown(sim.plant_at(Vector2i(1, 3))), "it is still grown")


func case_nobody_is_offered_it_on_the_first_visit() -> void:
	var s := home_with([["taro", 2, 2, 1]])
	s.visit.number = 1
	await open_home(s)
	await touch_plant("taro")
	await wait(1.5)
	check(token("dig").is_empty(), "the first plant stays where it is")


func case_a_garden_full_of_plants_is_told() -> void:
	await open_home(opened(home_with(plants_but([Vector2i(0, 5)], EVERY))))
	var ideas := Guide.ideas(sim, main.clock.now())
	check(ideas.any(func(i: Dictionary) -> bool: return i.id == "dig" and int(i.uid) > 0), "Nipper has it in mind")
	sim.mark_seen("dug")
	check(not Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "dig"), "until it has been done")
	check("ground past the edge" in main.hands._why_not({"id": "taro", "plant": true}), "and boards are named only because a plant can go on them")
	sim.state.bag.stored_items.append({"id": "boards", "from_place": "long_sand", "skin": null})
	check(not sim.place_stored("boards", Vector2i(6, 2), 0, main.clock.now()).is_empty() and sim.can_plant(Vector2i(6, 2)), "which it can")
	main.home.refresh()


func kinds() -> Array:
	return main.arrange.tokens.map(func(t: Dictionary) -> String: return t.kind)


func case_the_next_plant_can_be_dug_up_at_once() -> void:
	await open_home(home_with([["taro", 2, 2, 1], ["banana", 5, 3, 1]]))
	sim.mark_seen("dug")
	await hold_at(await spot(int(thing("taro").uid)))
	await tap_at(await wait_for_token("dig"))
	await wait(0.8)
	check(kinds() == ["back"], "Undo lies where the taro was: %s" % [kinds()])
	await hold_at(await spot(int(thing("banana").uid)))
	await wait_for_token("dig")
	check(kinds() == ["dig"], "held while Undo lies there, the next has Dig up and no Undo: %s" % [kinds()])
	await tap_at(token("dig").at)
	check(sim.state.home.plants.is_empty() and MakeSpace.potted(sim, "banana") == 1, "and it goes too")


func case_after_one_a_touch_is_enough_and_a_row_goes_at_once() -> void:
	await open_home(home_with([["banana", 1, 2, 1], ["taro", 3, 2, 1], ["taro", 4, 2, 2], ["banana", 5, 2, 1], ["taro", 4, 4, 1]]))
	sim.mark_seen("dug")
	var first: Dictionary = sim.plant_at(Vector2i(1, 2))
	var next: Dictionary = sim.plant_at(Vector2i(4, 2))
	await hold_at(await spot(int(first.uid)))
	await wait_for_token("dig")
	check(kinds() == ["dig"], "the first has no row beside it: %s" % [kinds()])
	check(main.arrange.in_line(next).size() == 2, "two stand in line with the middle one, and the one past the gap doesn't: %d" % main.arrange.in_line(next).size())
	await tap_at(token("dig").at)
	await wait(0.8)
	await tap_at(await spot(int(next.uid)))
	await wait_for_token("dig_row")
	check(kinds() == ["pick", "dig", "dig_row"], "a touch on the next, which is ripe, brings all it has: %s" % [kinds()])
	await tap_at(token("dig_row").at)
	check(sim.state.home.plants.size() == 1 and int(sim.state.home.plants[0].tile[1]) == 4, "the row of three is gone, and the one behind it stands")
	check(MakeSpace.potted(sim, "taro") == 2 and MakeSpace.potted(sim, "banana") == 2, "all in the satchel")
	await wait(0.8)
	check(kinds() == ["back"], "one Undo for the row: %s" % [kinds()])
	await tap_at(token("back").at)
	await wait(0.4)
	check(sim.state.home.plants.size() == 4 and MakeSpace.potted(sim, "banana") == 1, "and it brings all three back, not the first one")
	var again: Dictionary = sim.plant_at(Vector2i(4, 2))
	check(again.get("id") == "taro" and int(again.stage) == 2, "each where it stood, as large as it was")


func case_a_touch_digs_nothing_once_the_moment_has_passed() -> void:
	await open_home(home_with([["taro", 2, 2, 1], ["banana", 5, 3, 1]]))
	sim.mark_seen("dug")
	await hold_at(await spot(int(thing("taro").uid)))
	await tap_at(await wait_for_token("dig"))
	await wait(Arrange.UNDO_FOR + 1.5)
	await tap_at(await spot(int(thing("banana").uid)))
	await wait(1.0)
	check(token("dig").is_empty(), "a later touch is a touch again: %s" % [kinds()])
